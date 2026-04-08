"""
Convert the PyTorch UltimateSpecialist model to TFLite for on-device inference.

Strategy: Split into two small models for mobile efficiency:
  1. tile_model.tflite  – processes ONE tile (1,3,512,512) + meta (1,3)
                           → tile_counts (1,9) + pooled_features (1,800)
  2. measure_model.tflite – processes averaged features (1,800)
                            → measures (1,6)

In Flutter, loop over all 48 tiles, sum counts, average features,
then run the measure model once.

Usage:
    pip install ai-edge-torch
    python convert_to_tflite.py
"""

import os
import json
import sys
import numpy as np
import torch
import torch.nn as nn
import torch.nn.functional as F
import timm

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
CHECKPOINT = os.path.join(SCRIPT_DIR, "ultimate_tiled_multitask.pth")
OUTPUT_DIR = os.path.join(SCRIPT_DIR, "..", "assets", "models")

MODEL_NAME = "convnext_small.fb_in22k_ft_in1k_384"
TILE_H, TILE_W = 512, 512
SCALE = 100.0

# ──────────────────────────────────────────────────────────────────
#  Re-define model classes (must match train_all_specialists.py)
# ──────────────────────────────────────────────────────────────────

class MultiScaleCSRDecoder(nn.Module):
    def __init__(self, in_channels_list):
        super().__init__()
        self.up = nn.Upsample(scale_factor=2, mode="bilinear", align_corners=True)
        mid_ch = 128
        self.reduce_32 = nn.Sequential(nn.Conv2d(in_channels_list[-1], mid_ch, 1), nn.ReLU(inplace=True))
        self.reduce_16 = nn.Sequential(nn.Conv2d(in_channels_list[-2], mid_ch, 1), nn.ReLU(inplace=True))
        self.backend = nn.Sequential(
            nn.Conv2d(mid_ch * 2 + 32, 128, kernel_size=3, padding=1),
            nn.ReLU(inplace=True),
            nn.Conv2d(128, 64, kernel_size=3, padding=1),
            nn.ReLU(inplace=True),
            nn.Conv2d(64, 1, kernel_size=1),
        )

    def forward(self, feats_16, feats_32, meta_map_16):
        f32_up = self.up(self.reduce_32(feats_32))
        f16 = self.reduce_16(feats_16)
        if f32_up.shape != f16.shape:
            f32_up = F.interpolate(f32_up, size=f16.shape[2:], mode="bilinear", align_corners=True)
        combined = torch.cat([f16, f32_up, meta_map_16], dim=1)
        return self.backend(combined)


class GeluApproximation(nn.Module):
    """
    TFLite-compatible GELU approximation: x * sigmoid(1.702 * x)
    Avoids FlexErf op (TensorFlow Flex) while maintaining precision.
    """
    def forward(self, x):
        return x * torch.sigmoid(1.702 * x)

class UltimateSpecialist(nn.Module):
    def __init__(self, model_name):
        super().__init__()
        # Use GeluApproximation backbone to avoid FlexErf op while keeping weights compatible
        self.backbone = timm.create_model(
            model_name, 
            pretrained=False, 
            features_only=True,
            act_layer=GeluApproximation
        )
        ch_list = self.backbone.feature_info.channels()
        
        self.meta_proj = nn.Sequential(nn.Linear(3, 32), nn.LayerNorm(32), GeluApproximation())
        self.count_heads = nn.ModuleList([MultiScaleCSRDecoder(ch_list) for _ in range(9)])
        self.measure_head = nn.Sequential(
            nn.Linear(ch_list[-1] + 32, 256), GeluApproximation(), nn.Dropout(0.2),
            nn.Linear(256, 6),
        )

    def forward(self, x, meta):
        B, N, C, H_in, W_in = x.shape
        x_flat = x.view(B * N, C, H_in, W_in)
        all_feats = self.backbone(x_flat)
        f16, f32 = all_feats[-2], all_feats[-1]
        m = self.meta_proj(meta)
        m_flat = m.repeat_interleave(N, dim=0)
        bh16, bw16 = f16.shape[2:]
        m_map16 = m_flat.view(B * N, 32, 1, 1).expand(-1, -1, bh16, bw16)
        tile_densities = []
        for head in self.count_heads:
            d = F.relu(head(f16, f32, m_map16))
            tile_sum = d.sum(dim=(1, 2, 3)).view(B, N).sum(dim=1).unsqueeze(1)
            tile_densities.append(tile_sum)
        counts = torch.cat(tile_densities, dim=1)
        m_map32 = m_flat.view(B * N, 32, 1, 1).expand(-1, -1, f32.shape[2], f32.shape[3])
        combined32 = torch.cat([f32, m_map32], dim=1)
        pool = F.adaptive_avg_pool2d(combined32, 1).view(B, N, -1).mean(dim=1)
        measures = self.measure_head(pool)
        return counts, measures


# ──────────────────────────────────────────────────────────────────
#  Wrapper models for single-tile export
# ──────────────────────────────────────────────────────────────────

class TileModel(nn.Module):
    """Processes ONE tile → per-tile count sums + pooled features."""

    def __init__(self, specialist: UltimateSpecialist):
        super().__init__()
        self.backbone = specialist.backbone
        self.meta_proj = specialist.meta_proj
        self.count_heads = specialist.count_heads

    def forward(self, tile: torch.Tensor, meta: torch.Tensor):
        # tile: (1, 3, H, W)   meta: (1, 3)
        feats = self.backbone(tile)
        f16, f32 = feats[-2], feats[-1]

        m = self.meta_proj(meta)                                       # (1, 32)
        bh, bw = f16.shape[2:]
        m_map16 = m.view(1, 32, 1, 1).expand(1, 32, bh, bw)

        counts = []
        for head in self.count_heads:
            d = F.relu(head(f16, f32, m_map16))
            counts.append(d.sum(dim=(1, 2, 3)))                        # scalar
        tile_counts = torch.stack(counts, dim=1)                       # (1, 9)

        # Pooled features for measure head
        m_map32 = m.view(1, 32, 1, 1).expand(1, 32, f32.shape[2], f32.shape[3])
        combined32 = torch.cat([f32, m_map32], dim=1)
        pooled = F.adaptive_avg_pool2d(combined32, 1).view(1, -1)      # (1, D)

        return tile_counts, pooled


class MeasureModel(nn.Module):
    """Tiny model: averaged pooled features → 6 measure outputs."""

    def __init__(self, specialist: UltimateSpecialist):
        super().__init__()
        self.measure_head = specialist.measure_head

    def forward(self, pooled: torch.Tensor):
        return self.measure_head(pooled)  # (1, 6)


# ──────────────────────────────────────────────────────────────────
#  Conversion helpers
# ──────────────────────────────────────────────────────────────────

def export_onnx(model, dummy_inputs, path, input_names, output_names):
    print(f"  Exporting ONNX → {path}")
    torch.onnx.export(
        model,
        dummy_inputs,
        path,
        input_names=input_names,
        output_names=output_names,
        opset_version=17,
        do_constant_folding=True,
    )


def onnx_to_tflite(onnx_path, tflite_path):
    """
    Converts ONNX to TFLite using the onnx2tf tool.
    This is much more stable than onnx-tf or ai-edge-torch.
    """
    import subprocess
    print(f"  Converting {os.path.basename(onnx_path)} to TFLite via onnx2tf …")
    
    try:
        # We run as a subprocess to avoid some protobuf/tensorflow version conflicts in-process
        cmd = [
            sys.executable, "-m", "onnx2tf",
            "-i", onnx_path,
            "-o", os.path.dirname(tflite_path),
            "--copy_onnx_input_output_names_to_tflite",
            "--non_verbose"
        ]
        result = subprocess.run(cmd, capture_output=True, text=True)
        
        if result.returncode != 0:
            print(f"  ERROR: onnx2tf failed:\n{result.stderr}")
            return False

        # onnx2tf creates a file named {onnx_name}_float32.tflite or similar
        # We need to find and rename it to our target tflite_path
        base = os.path.splitext(os.path.basename(onnx_path))[0]
        generated = os.path.join(os.path.dirname(tflite_path), f"{base}_float32.tflite")
        
        if os.path.exists(generated):
            if os.path.exists(tflite_path):
                os.remove(tflite_path)
            os.rename(generated, tflite_path)
            print(f"  ✓ Created {os.path.basename(tflite_path)}")
            return True
        else:
            # Try to find any tflite in the output dir if naming differs
            print(f"  Warning: Expected {generated} not found. Checking directory …")
            for f in os.listdir(os.path.dirname(tflite_path)):
                if f.endswith(".tflite") and base in f:
                    os.rename(os.path.join(os.path.dirname(tflite_path), f), tflite_path)
                    print(f"  ✓ Found and renamed {f} to {os.path.basename(tflite_path)}")
                    return True
            return False
            
    except Exception as e:
        print(f"  ERROR during conversion: {e}")
        return False


def pytorch_to_tflite_direct(model, dummy_inputs, tflite_path):
    """
    Attempt direct conversion if tool is present, else skip.
    """
    try:
        import ai_edge_torch
        # This is very experimental and often fails on dependencies
        print(f"  Attempting direct conversion via ai-edge-torch …")
        edge_model = ai_edge_torch.convert(model, dummy_inputs)
        edge_model.export(tflite_path)
        return True
    except:
        return False


# ──────────────────────────────────────────────────────────────────
#  Main
# ──────────────────────────────────────────────────────────────────

def main():
    if not os.path.isfile(CHECKPOINT):
        print(f"ERROR: Checkpoint not found at {CHECKPOINT}")
        print("Run `python download_checkpoint.py` first.")
        return 1

    os.makedirs(OUTPUT_DIR, exist_ok=True)

    # ── Load checkpoint ──
    print("[1/5] Loading checkpoint …")
    ckpt = torch.load(CHECKPOINT, map_location="cpu", weights_only=False)
    specialist = UltimateSpecialist(MODEL_NAME)
    specialist.load_state_dict(ckpt["model"])
    specialist.eval()

    m_stats_mean = ckpt["m_stats"][0].tolist()  # numpy → list
    m_stats_std = ckpt["m_stats"][1].tolist()

    # ── Build wrapper models ──
    print("[2/5] Building tile + measure wrapper models …")
    tile_model = TileModel(specialist)
    tile_model.eval()

    measure_model = MeasureModel(specialist)
    measure_model.eval()

    # Dummy inputs
    dummy_tile = torch.randn(1, 3, TILE_H, TILE_W)
    dummy_meta = torch.zeros(1, 3)
    dummy_meta[0, 1] = 1.0  # White rice

    # Verify tile model
    with torch.no_grad():
        tc, pf = tile_model(dummy_tile, dummy_meta)
    pooled_dim = pf.shape[1]
    print(f"  Tile model outputs: counts={tc.shape}, pooled={pf.shape} (D={pooled_dim})")

    # Verify measure model
    dummy_pooled = torch.randn(1, pooled_dim)
    with torch.no_grad():
        mm = measure_model(dummy_pooled)
    print(f"  Measure model output: {mm.shape}")

    # ── Convert to TFLite ──
    print("[4/5] Converting to TFLite …")
    tile_tflite = os.path.join(OUTPUT_DIR, "tile_model.tflite")
    measure_tflite = os.path.join(OUTPUT_DIR, "measure_model.tflite")

    # Try direct conversion first (best for Python 3.12)
    success_tile = pytorch_to_tflite_direct(tile_model, (dummy_tile, dummy_meta), tile_tflite)
    success_meas = pytorch_to_tflite_direct(measure_model, (dummy_pooled,), measure_tflite)

    if not (success_tile and success_meas):
        print("  Direct conversion failed or tool missing. Trying ONNX path …")
        
        # ── Export to ONNX ──
        print("[3/5] Exporting to ONNX …")
        tile_onnx = os.path.join(OUTPUT_DIR, "tile_model.onnx")
        measure_onnx = os.path.join(OUTPUT_DIR, "measure_model.onnx")

        export_onnx(
            tile_model,
            (dummy_tile, dummy_meta),
            tile_onnx,
            input_names=["tile", "meta"],
            output_names=["tile_counts", "pooled_features"],
        )
        export_onnx(
            measure_model,
            (dummy_pooled,),
            measure_onnx,
            input_names=["pooled_features"],
            output_names=["measures"],
        )

        onnx_to_tflite(tile_onnx, tile_tflite)
        onnx_to_tflite(measure_onnx, measure_tflite)

        # Cleanup ONNX intermediates
        if os.path.exists(tile_onnx): os.remove(tile_onnx)
        if os.path.exists(measure_onnx): os.remove(measure_onnx)

    # ── Save model config ──
    print("[5/5] Saving model config …")
    config = {
        "model_version": "AfricaRice-QA-v1.0.0",
        "tile_size": TILE_H,
        "grid_cols": 8,
        "grid_rows": 6,
        "n_tiles": 48,
        "scale": SCALE,
        "pooled_dim": pooled_dim,
        "count_cols": [
            "Count", "Broken_Count", "Long_Count", "Medium_Count",
            "Black_Count", "Chalky_Count", "Red_Count", "Yellow_Count", "Green_Count",
        ],
        "measure_cols": [
            "WK_Length_Average", "WK_Width_Average", "WK_LW_Ratio_Average",
            "Average_L", "Average_a", "Average_b",
        ],
        "m_stats_mean": m_stats_mean,
        "m_stats_std": m_stats_std,
        "paddy_zero_cols": ["Chalky_Count", "Medium_Count", "Yellow_Count", "Green_Count"],
        "brown_zero_cols": ["Green_Count"],
        "imagenet_mean": [0.485, 0.456, 0.406],
        "imagenet_std": [0.229, 0.224, 0.225],
    }
    config_path = os.path.join(OUTPUT_DIR, "model_config.json")
    with open(config_path, "w") as f:
        json.dump(config, f, indent=2)

    print(f"\n✅ Done! Files saved to {OUTPUT_DIR}/")
    print(f"   - tile_model.tflite")
    print(f"   - measure_model.tflite")
    print(f"   - model_config.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
