import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../providers/app_state.dart';
import '../services/image_validation_service.dart';
import 'results_screen.dart';

/// Screen for capturing or selecting rice sample images
class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  final ImageValidationService _validationService = ImageValidationService();

  String? _selectedImagePath;
  ImageValidationResult? _validationResult;
  bool _isValidating = false;
  bool _isAnalyzing = false;
  String _selectedRiceType = 'White'; // Default type

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capture Sample'),
        actions: [
          Consumer<AppState>(
            builder: (context, state, _) {
              final isReal = state.isUsingRealModel;
              return Tooltip(
                message: isReal ? 'AI Model Active' : 'Mock Mode active',
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isReal
                        ? Colors.amber.withOpacity(0.2)
                        : Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isReal ? Colors.amber : Colors.white24,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isReal ? Icons.bolt : Icons.science_outlined,
                        color: isReal ? Colors.amber : Colors.white70,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isReal ? 'AI ON' : 'MOCK',
                        style: TextStyle(
                          color: isReal ? Colors.amber : Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _selectedImagePath == null
            ? _buildCaptureOptions()
            : _buildImagePreview(),
      ),
    );
  }

  // ─────────── Capture Options ───────────
  Widget _buildCaptureOptions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Blue background reminder (featured) ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade600, Colors.blue.shade400],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.color_lens_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Use a Blue Background',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Place rice grains on a blue surface for the most accurate analysis.',
                        style: TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Guidance tips ──
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: RiceQualityApp.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Tips for Best Results',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: RiceQualityApp.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...ImageValidationService.getCaptureGuidance().map(
                  (tip) => _buildGuidanceTip(tip),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ── Camera button ──
          _buildActionButton(
            icon: Icons.camera_alt_rounded,
            label: 'Take Photo',
            gradient: const LinearGradient(
              colors: [Color(0xFF1B6B4A), Color(0xFF2A8C62)],
            ),
            shadowColor: RiceQualityApp.primary,
            onPressed: _captureImage,
          ),
          const SizedBox(height: 14),

          // ── Gallery button ──
          _buildActionButton(
            icon: Icons.photo_library_rounded,
            label: 'Choose from Gallery',
            gradient: LinearGradient(
              colors: [Colors.blue.shade600, Colors.blue.shade400],
            ),
            shadowColor: Colors.blue,
            onPressed: _selectFromGallery,
          ),
        ],
      ),
    );
  }

  Widget _buildGuidanceTip(String tip) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: RiceQualityApp.success.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              color: RiceQualityApp.success,
              size: 14,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tip,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Gradient gradient,
    required Color shadowColor,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: shadowColor.withOpacity(0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────── Image Preview ───────────
  Widget _buildImagePreview() {
    return Column(
      children: [
        // Image preview
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                color: Colors.black,
                child: Image.file(
                  File(_selectedImagePath!),
                  fit: BoxFit.contain,
                ),
              ),
              if (_isValidating || _isAnalyzing)
                Container(
                  color: Colors.black54,
                  child: Center(
                    child: Consumer<AppState>(
                      builder: (context, state, _) {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 40),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isAnalyzing ? 'Analyzing Rice' : 'Validating',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: RiceQualityApp.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: _isAnalyzing
                                      ? state.analysisProgress
                                      : null,
                                  minHeight: 12,
                                  backgroundColor: Colors.grey.shade200,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _isAnalyzing
                                        ? RiceQualityApp.accent
                                        : RiceQualityApp.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _isAnalyzing
                                    ? state.analysisStatus
                                    : 'Checking image quality...',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Rice Type Selection
        _buildRiceTypeSelector(),

        // Validation feedback
        if (_validationResult != null && !_isValidating)
          _buildValidationFeedback(),

        // Action buttons
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Retake button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isAnalyzing ? null : _resetSelection,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  label: const Text('Retake'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Analyze button
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed:
                      (_isAnalyzing || !(_validationResult?.isValid ?? false))
                      ? null
                      : () => _analyzeImage(_selectedRiceType),
                  icon: const Icon(Icons.analytics_rounded, size: 20),
                  label: const Text('Analyze'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RiceQualityApp.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────── Validation Feedback ───────────
  Widget _buildValidationFeedback() {
    final result = _validationResult!;
    final hasIssues = result.warnings.isNotEmpty || result.errors.isNotEmpty;

    Color bgColor;
    Color fgColor;
    IconData icon;
    String message;

    if (!result.isValid) {
      bgColor = const Color(0xFFFEE2E2);
      fgColor = RiceQualityApp.error;
      icon = Icons.error_rounded;
      message = 'Image cannot be analyzed';
    } else if (result.warnings.isNotEmpty) {
      bgColor = const Color(0xFFFEF3C7);
      fgColor = const Color(0xFFD97706);
      icon = Icons.warning_rounded;
      message = 'Acceptable with warnings';
    } else {
      bgColor = const Color(0xFFDCFCE7);
      fgColor = RiceQualityApp.success;
      icon = Icons.check_circle_rounded;
      message = 'Image looks good!';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      color: bgColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: fgColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          if (hasIssues) ...[
            const SizedBox(height: 8),
            ...result.errors.map(
              (e) => _buildFeedbackItem(e, RiceQualityApp.error),
            ),
            ...result.warnings.map(
              (w) => _buildFeedbackItem(w, const Color(0xFFD97706)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeedbackItem(String message, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 13, color: color)),
          ),
        ],
      ),
    );
  }

  // ─────────── Actions ───────────
  Future<void> _captureImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (image != null) await _processSelectedImage(image.path);
    } catch (e) {
      _showError('Failed to capture image: $e');
    }
  }

  Future<void> _selectFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (image != null) await _processSelectedImage(image.path);
    } catch (e) {
      _showError('Failed to select image: $e');
    }
  }

  Future<void> _processSelectedImage(String path) async {
    setState(() {
      _selectedImagePath = path;
      _isValidating = true;
      _validationResult = null;
    });

    try {
      final result = await _validationService.validateImage(path);
      setState(() {
        _validationResult = result;
        _isValidating = false;
      });
    } catch (e) {
      setState(() => _isValidating = false);
      _showError('Failed to validate image: $e');
    }
  }

  void _resetSelection() {
    setState(() {
      _selectedImagePath = null;
      _validationResult = null;
    });
  }

  Future<void> _analyzeImage(String riceType) async {
    if (_selectedImagePath == null) return;
    setState(() => _isAnalyzing = true);

    try {
      final appState = context.read<AppState>();
      final analysis = await appState.analyzeImage(
        _selectedImagePath!,
        riceType: riceType,
      );
      setState(() => _isAnalyzing = false);

      if (analysis != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => ResultsScreen(analysis: analysis)),
        );
      } else if (mounted && appState.error != null) {
        _showError(appState.error!);
      }
    } catch (e) {
      setState(() => _isAnalyzing = false);
      _showError('Analysis failed: $e');
    }
  }

  // ─────────── Rice Type Selector ───────────
  Widget _buildRiceTypeSelector() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Rice Type',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: RiceQualityApp.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildRiceTypeChip('White'),
              const SizedBox(width: 8),
              _buildRiceTypeChip('Brown'),
              const SizedBox(width: 8),
              _buildRiceTypeChip('Paddy'),
            ],
          ),
          const Divider(height: 32),
        ],
      ),
    );
  }

  Widget _buildRiceTypeChip(String type) {
    final isSelected = _selectedRiceType == type;
    return ChoiceChip(
      label: Text(type),
      selected: isSelected,
      onSelected: _isAnalyzing
          ? null
          : (selected) {
              if (selected) {
                setState(() => _selectedRiceType = type);
              }
            },
      selectedColor: RiceQualityApp.primary.withOpacity(0.2),
      labelStyle: TextStyle(
        color: isSelected
            ? RiceQualityApp.primary
            : RiceQualityApp.textSecondary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      backgroundColor: Colors.grey.shade100,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected ? RiceQualityApp.primary : Colors.transparent,
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: RiceQualityApp.error),
    );
  }
}
