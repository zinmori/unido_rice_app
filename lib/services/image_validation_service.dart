import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart' show debugPrint;
import 'package:image/image.dart' as img;

/// Result of image validation
class ImageValidationResult {
  final bool isValid;
  final List<String> warnings;
  final List<String> errors;
  final double brightness;
  final double blurScore;
  final bool hasBlueBackground;

  ImageValidationResult({
    required this.isValid,
    required this.warnings,
    required this.errors,
    required this.brightness,
    required this.blurScore,
    required this.hasBlueBackground,
  });
}

/// Service for validating rice sample images before analysis
class ImageValidationService {
  static final ImageValidationService _instance =
      ImageValidationService._internal();
  factory ImageValidationService() => _instance;
  ImageValidationService._internal();

  // Thresholds for validation
  static const double minBrightness = 0.2; // Too dark threshold
  static const double maxBrightness = 0.9; // Too bright/overexposed threshold
  static const double minBlurScore = 50.0; // Minimum sharpness score
  static const double blueBackgroundThreshold = 0.3; // Blue ratio threshold

  /// Validate an image for rice quality analysis
  Future<ImageValidationResult> validateImage(String imagePath) async {
    final warnings = <String>[];
    final errors = <String>[];

    // Read image
    final imageFile = File(imagePath);
    if (!await imageFile.exists()) {
      return ImageValidationResult(
        isValid: false,
        warnings: [],
        errors: ['Image file not found'],
        brightness: 0,
        blurScore: 0,
        hasBlueBackground: false,
      );
    }

    final imageBytes = await imageFile.readAsBytes();
    final image = img.decodeImage(imageBytes);

    if (image == null) {
      return ImageValidationResult(
        isValid: false,
        warnings: [],
        errors: ['Could not read image file'],
        brightness: 0,
        blurScore: 0,
        hasBlueBackground: false,
      );
    }

    // Check image dimensions
    if (image.width < 200 || image.height < 200) {
      errors.add('Image resolution too low (minimum 200x200 pixels)');
    }

    // Calculate brightness
    final brightness = _calculateBrightness(image);
    if (brightness < minBrightness) {
      warnings.add('Image appears too dark. Try better lighting.');
    } else if (brightness > maxBrightness) {
      warnings.add('Image appears overexposed. Reduce lighting.');
    }

    // Determine if image is valid (no critical errors)
    final isValid = errors.isEmpty;

    // Calculate these for internal logging, but don't add warnings/errors
    final blurScore = _calculateBlurScore(image);
    final hasBlueBackground = _detectBlueBackground(image);

    return ImageValidationResult(
      isValid: isValid,
      warnings: warnings,
      errors: errors,
      brightness: brightness,
      blurScore: blurScore,
      hasBlueBackground: hasBlueBackground,
    );
  }

  /// Calculate average brightness of image (0-1 scale)
  double _calculateBrightness(img.Image image) {
    double totalBrightness = 0;
    int pixelCount = 0;

    // Sample pixels for efficiency
    final stepX = max(1, image.width ~/ 50);
    final stepY = max(1, image.height ~/ 50);

    for (int y = 0; y < image.height; y += stepY) {
      for (int x = 0; x < image.width; x += stepX) {
        final pixel = image.getPixel(x, y);
        // Calculate perceived brightness using luminosity formula
        final brightness =
            (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b) / 255;
        totalBrightness += brightness;
        pixelCount++;
      }
    }

    return totalBrightness / pixelCount;
  }

  /// Calculate blur score using Laplacian variance
  /// Higher score = sharper image
  double _calculateBlurScore(img.Image image) {
    // Convert to grayscale for blur detection
    final grayscale = img.grayscale(image);

    // Laplacian kernel for edge detection
    final kernel = [0, 1, 0, 1, -4, 1, 0, 1, 0];

    double sumVariance = 0;
    int count = 0;

    // Sample the image for efficiency
    final stepX = max(1, grayscale.width ~/ 100);
    final stepY = max(1, grayscale.height ~/ 100);

    for (int y = 1; y < grayscale.height - 1; y += stepY) {
      for (int x = 1; x < grayscale.width - 1; x += stepX) {
        double laplacian = 0;
        int kernelIndex = 0;

        for (int ky = -1; ky <= 1; ky++) {
          for (int kx = -1; kx <= 1; kx++) {
            final pixel = grayscale.getPixel(x + kx, y + ky);
            laplacian += pixel.r * kernel[kernelIndex];
            kernelIndex++;
          }
        }

        sumVariance += laplacian * laplacian;
        count++;
      }
    }

    return sumVariance / count;
  }

  /// Detect if image has blue background (consistent with training data)
  bool _detectBlueBackground(img.Image image) {
    int bluePixelCount = 0;
    int sampledPixelCount = 0;

    // Sample from a 10% inset to avoid border artifacts
    final insetX = (image.width * 0.1).toInt();
    final insetY = (image.height * 0.1).toInt();

    // Sample points along the inset rectangle
    // Top and bottom inset edges
    for (int x = insetX; x < image.width - insetX; x += 10) {
      for (int y in [insetY, image.height - insetY - 1]) {
        if (y >= 0 && y < image.height) {
          final pixel = image.getPixel(x, y);
          sampledPixelCount++;
          if (_isBlueish(
            pixel.r.toDouble(),
            pixel.g.toDouble(),
            pixel.b.toDouble(),
          )) {
            bluePixelCount++;
          }
        }
      }
    }

    // Left and right inset edges
    for (int y = insetY; y < image.height - insetY; y += 10) {
      for (int x in [insetX, image.width - insetX - 1]) {
        if (x >= 0 && x < image.width) {
          final pixel = image.getPixel(x, y);
          sampledPixelCount++;
          if (_isBlueish(
            pixel.r.toDouble(),
            pixel.g.toDouble(),
            pixel.b.toDouble(),
          )) {
            bluePixelCount++;
          }
        }
      }
    }

    if (sampledPixelCount == 0) return false;
    final blueRatio = bluePixelCount / sampledPixelCount;
    debugPrint('Background blue ratio: $blueRatio');

    return blueRatio > blueBackgroundThreshold;
  }

  /// Check if a pixel colour is blue-ish
  bool _isBlueish(double r, double g, double b) {
    // Relaxed blue detection: blue component should be the strongest
    // and have a certain minimum intensity.
    // We also check that it's not too close to "grey" (saturation).
    final maxRG = max(r, g);
    return b > maxRG * 1.1 && b > 60;
  }

  /// Get capture guidance tips
  static List<String> getCaptureGuidance() {
    return [
      'Use a blue background for best results',
      'Spread rice grains in a single layer',
      'Avoid shadows over the sample',
      'Ensure good, even lighting',
      'Hold the camera steady to avoid blur',
      'Fill most of the frame with rice',
      'Avoid reflections and glare',
    ];
  }

  /// Get validation feedback message
  static String getValidationFeedback(ImageValidationResult result) {
    if (result.errors.isNotEmpty) {
      return result.errors.first;
    }
    if (result.warnings.isNotEmpty) {
      return result.warnings.first;
    }
    return 'Image looks good!';
  }
}
