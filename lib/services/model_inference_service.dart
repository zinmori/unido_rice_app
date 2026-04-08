import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import 'classification_service.dart';

/// Service for running TensorFlow Lite model inference on rice images.
///
/// Uses a two-model architecture for mobile efficiency:
///   1. tile_model  – processes one tile at a time → counts + pooled features
///   2. measure_model – takes averaged features → 6 measurement outputs
class ModelInferenceService {
  static final ModelInferenceService _instance =
      ModelInferenceService._internal();
  factory ModelInferenceService() => _instance;
  ModelInferenceService._internal();

  Interpreter? _tileInterpreter;
  Interpreter? _measureInterpreter;
  Map<String, dynamic>? _config;
  bool _isInitialized = false;

  /// Model version for traceability
  static const String modelVersion = 'AfricaRice-QA-v1.0.0';

  /// Check if model is initialized
  bool get isInitialized => _isInitialized;

  /// Check if the real TFLite models are loaded
  bool get isUsingRealModel =>
      _tileInterpreter != null && _measureInterpreter != null;

  // ─────── Config accessors (with defaults) ───────

  int get _tileSize => (_config?['tile_size'] as int?) ?? 512;
  int get _gridCols => (_config?['grid_cols'] as int?) ?? 8;
  int get _gridRows => (_config?['grid_rows'] as int?) ?? 6;
  double get _scale => (_config?['scale'] as num?)?.toDouble() ?? 100.0;

  List<double> get _imgMean =>
      (_config?['imagenet_mean'] as List?)
          ?.cast<num>()
          .map((e) => e.toDouble())
          .toList() ??
      [0.485, 0.456, 0.406];
  List<double> get _imgStd =>
      (_config?['imagenet_std'] as List?)
          ?.cast<num>()
          .map((e) => e.toDouble())
          .toList() ??
      [0.229, 0.224, 0.225];

  List<double> get _mStatsMean =>
      (_config?['m_stats_mean'] as List?)
          ?.cast<num>()
          .map((e) => e.toDouble())
          .toList() ??
      List.filled(6, 0.0);
  List<double> get _mStatsStd =>
      (_config?['m_stats_std'] as List?)
          ?.cast<num>()
          .map((e) => e.toDouble())
          .toList() ??
      List.filled(6, 1.0);

  List<String> get _paddyZeroCols =>
      (_config?['paddy_zero_cols'] as List?)?.cast<String>() ?? [];
  List<String> get _brownZeroCols =>
      (_config?['brown_zero_cols'] as List?)?.cast<String>() ?? [];

  // ─────── Initialization ───────

  /// Initialize the TFLite interpreters and load config
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Load config
      final configStr = await rootBundle.loadString(
        'assets/models/model_config.json',
      );
      _config = json.decode(configStr);

      // Load tile model (using float16 version for smaller footprint)
      _tileInterpreter = await Interpreter.fromAsset(
        'assets/models/tile_model_float16.tflite',
      );

      debugPrint('Tile Model Inputs:');
      for (var t in _tileInterpreter!.getInputTensors()) {
        debugPrint('  - name: ${t.name}, shape: ${t.shape}, type: ${t.type}');
      }
      debugPrint('Tile Model Outputs:');
      for (var t in _tileInterpreter!.getOutputTensors()) {
        debugPrint('  - name: ${t.name}, shape: ${t.shape}, type: ${t.type}');
      }

      // Load measure model (using float16 version)
      _measureInterpreter = await Interpreter.fromAsset(
        'assets/models/measure_model_float16.tflite',
      );

      debugPrint('Measure Model Inputs:');
      for (var t in _measureInterpreter!.getInputTensors()) {
        debugPrint('  - name: ${t.name}, shape: ${t.shape}, type: ${t.type}');
      }

      _isInitialized = true;
      debugPrint('✓ TFLite models loaded successfully');
    } catch (e) {
      debugPrint('Warning: Could not load TFLite models: $e');
      debugPrint('Using mock inference for development.');
      _isInitialized = true; // Allow app to run with mock data
    }
  }

  // ─────── Image Tiling ───────

  /// Split image into an NxM grid of tiles, each resized to tileSize
  /// Split image into an NxM grid of tiles, each resized to tileSize
  List<img.Image> _getTiles(img.Image image) {
    // Dynamic grid: ensure tiles remain square-ish regardless of orientation
    final int gridCols;
    final int gridRows;

    if (image.width >= image.height) {
      gridCols = _gridCols;
      gridRows = _gridRows;
    } else {
      gridCols = _gridRows;
      gridRows = _gridCols;
    }

    final stepH = image.height ~/ gridRows;
    final stepW = image.width ~/ gridCols;
    final tiles = <img.Image>[];

    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        final y1 = r * stepH;
        final x1 = c * stepW;
        final y2 = (r < gridRows - 1) ? (r + 1) * stepH : image.height;
        final x2 = (c < gridCols - 1) ? (c + 1) * stepW : image.width;

        var tile = img.copyCrop(
          image,
          x: x1,
          y: y1,
          width: x2 - x1,
          height: y2 - y1,
        );
        tile = img.copyResize(
          tile,
          width: _tileSize,
          height: _tileSize,
          interpolation: img.Interpolation.linear,
        );
        tiles.add(tile);
      }
    }
    return tiles;
  }

  /// Convert a tile to normalized float tensor [1, H, W, 3] (NHWC, ImageNet normalised)
  List<List<List<List<double>>>> _tileToTensor(img.Image tile) {
    final h = tile.height;
    final w = tile.width;
    final mean = _imgMean;
    final std = _imgStd;

    // NHWC format: [1][H][W][3]
    return List.generate(
      1,
      (_) => List.generate(h, (y) {
        return List.generate(w, (x) {
          final pixel = tile.getPixel(x, y);

          return [
            (pixel.r / 255.0 - mean[0]) / std[0],
            (pixel.g / 255.0 - mean[1]) / std[1],
            (pixel.b / 255.0 - mean[2]) / std[2],
          ];
        });
      }),
    );
  }

  /// Create one-hot meta tensor for rice type
  List<List<double>> _riceTypeMeta(String riceType) {
    final meta = [0.0, 0.0, 0.0];
    switch (riceType) {
      case 'Paddy':
        meta[0] = 1.0;
        break;
      case 'White':
        meta[1] = 1.0;
        break;
      case 'Brown':
        meta[2] = 1.0;
        break;
    }
    return [meta]; // shape [1, 3]
  }

  // ─────── Inference ───────

  /// Run inference on an image and return analysis results
  Future<RiceAnalysis> runInference({
    required String imagePath,
    required String userId,
    String riceType = 'White',
    double? latitude,
    double? longitude,
    Function(String, double)? onProgress,
  }) async {
    onProgress?.call('Initializing AI model...', 0.1);
    await initialize();

    Map<String, dynamic> outputs;

    if (_tileInterpreter != null && _measureInterpreter != null) {
      outputs = await _runRealInference(imagePath, riceType, onProgress);
    } else {
      onProgress?.call('Generating mock results...', 0.5);
      outputs = _generateMockOutput();
      await Future.delayed(const Duration(milliseconds: 800));
    }

    onProgress?.call('Finalizing report...', 0.9);

    // Apply rice-type-specific zeroing
    _applyClassZeroing(outputs, riceType);

    final total = outputs['totalGrainCount'] as int;

    // Apply classifications using existing service
    final classifications = ClassificationService.classifyFromModelOutput(
      totalGrainCount: total,
      brokenGrainCount: outputs['brokenGrainCount'] as int,
      longGrainCount: outputs['longGrainCount'] as int,
      mediumGrainCount: outputs['mediumGrainCount'] as int,
      blackCount: outputs['blackCount'] as int,
      chalkyCount: outputs['chalkyCount'] as int,
      redCount: outputs['redCount'] as int,
      yellowCount: outputs['yellowCount'] as int,
      greenCount: outputs['greenCount'] as int,
      averageLength: outputs['averageLength'] as double,
      averageWidth: outputs['averageWidth'] as double,
    );

    onProgress?.call('Done', 1.0);

    return RiceAnalysis(
      id: const Uuid().v4(),
      userId: userId,
      imagePath: imagePath,
      analysisDate: DateTime.now(),
      latitude: latitude,
      longitude: longitude,
      modelVersion: modelVersion,
      totalGrainCount: total,
      brokenGrainCount: outputs['brokenGrainCount'] as int,
      longGrainCount: outputs['longGrainCount'] as int,
      mediumGrainCount: outputs['mediumGrainCount'] as int,
      blackCount: outputs['blackCount'] as int,
      chalkyCount: outputs['chalkyCount'] as int,
      redCount: outputs['redCount'] as int,
      yellowCount: outputs['yellowCount'] as int,
      greenCount: outputs['greenCount'] as int,
      averageLength: outputs['averageLength'] as double,
      averageWidth: outputs['averageWidth'] as double,
      lengthWidthRatio: outputs['lengthWidthRatio'] as double,
      labL: outputs['labL'] as double,
      labA: outputs['labA'] as double,
      labB: outputs['labB'] as double,
      millingGrade: classifications['millingGrade'] as String,
      grainShapeClass: classifications['grainShapeClass'] as String,
      grainLengthClass: classifications['grainLengthClass'] as String,
      chalkinessStatus: classifications['chalkinessStatus'] as String,
      consistencyStatus: classifications['consistencyStatus'] as String,
      qualityWarnings: classifications['qualityWarnings'] as List<String>,
    );
  }

  /// Real inference: tile image, run tile model on each, aggregate, run measure model
  Future<Map<String, dynamic>> _runRealInference(
    String imagePath,
    String riceType,
    Function(String, double)? onProgress,
  ) async {
    onProgress?.call('Reading image data...', 0.15);
    // Load and decode image
    final imageFile = File(imagePath);
    final imageBytes = await imageFile.readAsBytes();
    img.Image? image = img.decodeImage(imageBytes);
    if (image == null) throw Exception('Failed to decode image');

    onProgress?.call('Tiling sample for analysis...', 0.25);
    // Tile the image
    final tiles = _getTiles(image);
    final meta = _riceTypeMeta(riceType);

    // Accumulate counts and features across tiles
    final countSums = List.filled(9, 0.0);
    final poolOutShape = _tileInterpreter!.getOutputTensor(1).shape;
    final pooledDim = poolOutShape.last;
    final featureAccum = List.filled(pooledDim, 0.0);

    debugPrint('Processing ${tiles.length} tiles …');

    for (int i = 0; i < tiles.length; i++) {
      final progress = 0.25 + (i / tiles.length) * 0.6;
      final status = 'Processing rice grains (${i + 1}/${tiles.length})...';
      onProgress?.call(status, progress);

      // Yield to UI thread to prevent freezing
      await Future.delayed(Duration.zero);

      final tileTensor = _tileToTensor(tiles[i]);

      // Prepare outputs
      final tileCountOut = List.generate(1, (_) => List.filled(9, 0.0));
      final pooledOut = List.generate(1, (_) => List.filled(pooledDim, 0.0));

      // Run tile model
      _tileInterpreter!.runForMultipleInputs(
        [tileTensor, meta],
        {0: tileCountOut, 1: pooledOut},
      );

      // Accumulate
      for (int j = 0; j < 9; j++) {
        countSums[j] += tileCountOut[0][j];
      }
      for (int j = 0; j < pooledDim; j++) {
        featureAccum[j] += pooledOut[0][j];
      }
    }

    // Average features
    for (int j = 0; j < pooledDim; j++) {
      featureAccum[j] /= tiles.length;
    }

    // Run measure model
    final measIn = [featureAccum];
    final measOut = List.generate(1, (_) => List.filled(6, 0.0));
    _measureInterpreter!.run(measIn, measOut);

    // De-scale counts
    final rawCounts = countSums.map((c) => c / _scale).toList();

    // De-normalise measures
    final rawMeasures = List.generate(6, (i) {
      return measOut[0][i] * (_mStatsStd[i] + 1e-8) + _mStatsMean[i];
    });

    // Build output map
    // Count order: Count, Broken, Long, Medium, Black, Chalky, Red, Yellow, Green
    return {
      'totalGrainCount': rawCounts[0].round().clamp(0, 99999),
      'brokenGrainCount': rawCounts[1].round().clamp(0, 99999),
      'longGrainCount': rawCounts[2].round().clamp(0, 99999),
      'mediumGrainCount': rawCounts[3].round().clamp(0, 99999),
      'blackCount': rawCounts[4].round().clamp(0, 99999),
      'chalkyCount': rawCounts[5].round().clamp(0, 99999),
      'redCount': rawCounts[6].round().clamp(0, 99999),
      'yellowCount': rawCounts[7].round().clamp(0, 99999),
      'greenCount': rawCounts[8].round().clamp(0, 99999),
      // Measure order: Length, Width, L/W Ratio, L*, a*, b*
      'averageLength': rawMeasures[0],
      'averageWidth': rawMeasures[1],
      'lengthWidthRatio': rawMeasures[2],
      'labL': rawMeasures[3],
      'labA': rawMeasures[4],
      'labB': rawMeasures[5],
    };
  }

  /// Apply rice-type-specific zeroing (Paddy / Brown constraints)
  void _applyClassZeroing(Map<String, dynamic> outputs, String riceType) {
    final zeroCols = <String>[];
    if (riceType == 'Paddy') zeroCols.addAll(_paddyZeroCols);
    if (riceType == 'Brown') zeroCols.addAll(_brownZeroCols);

    final colToKey = {
      'Medium_Count': 'mediumGrainCount',
      'Black_Count': 'blackCount',
      'Chalky_Count': 'chalkyCount',
      'Red_Count': 'redCount',
      'Yellow_Count': 'yellowCount',
      'Green_Count': 'greenCount',
    };

    for (final col in zeroCols) {
      final key = colToKey[col];
      if (key != null) outputs[key] = 0;
    }
  }

  // ─────── Mock Output (development fallback) ───────

  Map<String, dynamic> _generateMockOutput() {
    final random = DateTime.now().millisecondsSinceEpoch;
    final seed = random % 100;
    final totalGrains = 150 + (seed % 100);
    final brokenGrains = (totalGrains * (0.05 + (seed % 20) / 100)).round();
    final longGrains = (totalGrains * (0.6 + (seed % 30) / 100)).round();
    final remaining = totalGrains - longGrains;
    final mediumGrains = (remaining * 0.7).round();

    return {
      'totalGrainCount': totalGrains,
      'brokenGrainCount': brokenGrains,
      'longGrainCount': longGrains,
      'mediumGrainCount': mediumGrains,
      'blackCount': (totalGrains * 0.02).round(),
      'chalkyCount': (totalGrains * 0.08).round(),
      'redCount': (totalGrains * 0.015).round(),
      'yellowCount': (totalGrains * 0.03).round(),
      'greenCount': (totalGrains * 0.01).round(),
      'averageLength': 6.5 + (seed % 20) / 10,
      'averageWidth': 2.0 + (seed % 8) / 10,
      'labL': 65.0 + (seed % 15),
      'labA': -1.0 + (seed % 10) / 5,
      'labB': 10.0 + (seed % 15) / 2,
    };
  }

  // ─────── Utilities ───────

  /// Save processed image to app directory
  Future<String> saveImageToAppDirectory(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${appDir.path}/rice_images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    final fileName = '${const Uuid().v4()}.jpg';
    final destPath = '${imagesDir.path}/$fileName';
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  /// Clean up resources
  void dispose() {
    _tileInterpreter?.close();
    _measureInterpreter?.close();
    _tileInterpreter = null;
    _measureInterpreter = null;
    _isInitialized = false;
  }
}
