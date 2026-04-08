import '../models/rice_analysis.dart';

/// Service for classifying rice quality based on AfricaRice standards
class ClassificationService {
  /// Model version for traceability
  static const String modelVersion = 'AfricaRice-QA-v1.0.0';

  /// Classify milling grade based on broken percentage
  /// Less than 5% broken = premium
  /// 10% broken = grade 1
  /// 15% broken = grade 2
  /// 20% broken = grade 3
  static String classifyMillingGrade(double brokenPercent) {
    if (brokenPercent < 5) {
      return 'Premium';
    } else if (brokenPercent < 15) {
      // Assuming < 15 covers the "10%" tier before hitting "15%" tier
      return 'Grade 1';
    } else if (brokenPercent < 20) {
      return 'Grade 2';
    } else if (brokenPercent == 20 ||
        (brokenPercent > 20 && brokenPercent < 30)) {
      // The rules say 20% broken = grade 3. Anything strictly above is Below Grade 3.
      return 'Grade 3';
    } else {
      return 'Below Grade 3';
    }
  }

  /// Get milling grade description
  static String getMillingGradeDescription(String grade) {
    switch (grade) {
      case 'Premium':
        return 'Excellent quality - Less than 5% broken grains';
      case 'Grade 1':
        return 'High quality - Around 10% broken grains';
      case 'Grade 2':
        return 'Standard quality - Around 15% broken grains';
      case 'Grade 3':
        return 'Lower quality - 20% broken grains';
      default:
        return 'Below standard - More than 20% broken grains';
    }
  }

  /// Classify grain shape based on length-width ratio
  /// LWR < 2.1 = Bold; LWR 2.2-2.9 = Medium; LWR > 3 = Slender
  static String classifyGrainShape(double lengthWidthRatio) {
    if (lengthWidthRatio < 2.2) {
      // < 2.1 is Bold. Between 2.1 and 2.2 is an edge case, we'll put < 2.2 as Bold.
      return 'Bold';
    } else if (lengthWidthRatio <= 2.9) {
      return 'Medium';
    } else {
      return 'Slender';
    }
  }

  /// Get grain shape description
  static String getGrainShapeDescription(String shape) {
    switch (shape) {
      case 'Bold':
        return 'Short and round grains (L/W ratio < 2.2)';
      case 'Medium':
        return 'Medium-sized grains (L/W ratio 2.2-2.9)';
      case 'Slender':
        return 'Long and thin grains (L/W ratio > 2.9)';
      default:
        return 'Unknown grain shape';
    }
  }

  /// Classify grain length class based on percentages
  /// Long percent > 90% = Long grain
  /// Medium percent > 90% = Medium grain
  /// Short percent > 90% = Short. If none, then MIXED.
  static String classifyGrainLengthClass({
    required double longPercent,
    required double mediumPercent,
    required double shortPercent,
  }) {
    if (longPercent > 90) {
      return 'Long Grain';
    } else if (mediumPercent > 90) {
      return 'Medium Grain';
    } else if (shortPercent > 90) {
      return 'Short Grain';
    } else {
      return 'Mixed';
    }
  }

  /// Get grain length class description
  static String getGrainLengthClassDescription(String lengthClass) {
    switch (lengthClass) {
      case 'Long Grain':
        return 'Predominantly long grains (>90%)';
      case 'Medium Grain':
        return 'Predominantly medium grains (>90%)';
      case 'Short Grain':
        return 'Predominantly short grains (>90%)';
      case 'Mixed':
        return 'Mixed grain lengths - no dominant type';
      default:
        return 'Unknown grain length class';
    }
  }

  /// Classify chalkiness status
  /// < 20% chalky = Not Chalky
  /// >= 20% chalky = Chalky
  static String classifyChalkinessStatus(double chalkyPercent) {
    if (chalkyPercent < 20) {
      return 'Not Chalky';
    } else {
      return 'Chalky';
    }
  }

  /// Get chalkiness description
  static String getChalkinessDescription(String status) {
    switch (status) {
      case 'Not Chalky':
        return 'Good translucency - Less than 20% chalky grains';
      case 'Chalky':
        return 'High chalkiness - 20% or more chalky grains';
      default:
        return 'Unknown chalkiness status';
    }
  }

  /// Determine consistency status based on grain length distribution
  static String classifyConsistencyStatus({
    required double longPercent,
    required double mediumPercent,
    required double shortPercent,
  }) {
    if (longPercent > 90 || mediumPercent > 90 || shortPercent > 90) {
      return 'Consistent';
    }
    return 'Mixed';
  }

  /// Get consistency description
  static String getConsistencyDescription(String status) {
    switch (status) {
      case 'Consistent':
        return 'Uniform grain size - Single type dominates (>90%)';
      case 'Mostly Consistent':
        return 'Fairly uniform - One type dominates (>70%)';
      case 'Mixed':
        return 'Variable grain sizes - No dominant type';
      default:
        return 'Unknown consistency status';
    }
  }

  /// Generate quality warnings based on colour percentages
  static List<String> generateQualityWarnings({
    required double blackPercent,
    required double greenPercent,
    required double redPercent,
    required double yellowPercent,
    bool isParboiled = false,
  }) {
    final warnings = <String>[];

    // Black percent > 10%: damaged or defective grains
    if (blackPercent > 10) {
      warnings.add(
        'High damaged/defective grains (${blackPercent.toStringAsFixed(1)}% black)',
      );
    }

    // Green percent > 10%: immature grains
    if (greenPercent > 10) {
      warnings.add(
        'High immature grains (${greenPercent.toStringAsFixed(1)}% green)',
      );
    }

    // Red percent > 10%: grains with red strips
    if (redPercent > 10) {
      warnings.add(
        'High red-striped grains (${redPercent.toStringAsFixed(1)}% red)',
      );
    }

    // Yellow percent > 10% in non-parboiled polish rice: fermented grains
    if (yellowPercent > 10 && !isParboiled) {
      warnings.add(
        'Possible fermented grains (${yellowPercent.toStringAsFixed(1)}% yellow)',
      );
    }

    return warnings;
  }

  /// Get overall quality summary
  static String getOverallQualitySummary(RiceAnalysis analysis) {
    final grade = analysis.millingGrade;
    final warnings = analysis.qualityWarnings;

    if (grade == 'Premium' && warnings.isEmpty) {
      return 'Excellent Quality';
    } else if ((grade == 'Premium' || grade == 'Grade 1') &&
        warnings.length <= 1) {
      return 'Good Quality';
    } else if (grade == 'Grade 2' || warnings.length <= 2) {
      return 'Acceptable Quality';
    } else {
      return 'Needs Attention';
    }
  }

  /// Get quality summary colour
  static String getQualitySummaryColour(String summary) {
    switch (summary) {
      case 'Excellent Quality':
        return '#4CAF50'; // Green
      case 'Good Quality':
        return '#8BC34A'; // Light Green
      case 'Acceptable Quality':
        return '#FFC107'; // Amber
      case 'Needs Attention':
        return '#FF5722'; // Deep Orange
      default:
        return '#9E9E9E'; // Grey
    }
  }

  /// Create full classification from raw model outputs
  static Map<String, dynamic> classifyFromModelOutput({
    required int totalGrainCount,
    required int brokenGrainCount,
    required int longGrainCount,
    required int mediumGrainCount,
    required int blackCount,
    required int chalkyCount,
    required int redCount,
    required int yellowCount,
    required int greenCount,
    required double averageLength,
    required double averageWidth,
    bool isParboiled = false,
  }) {
    final brokenPercent = totalGrainCount > 0
        ? (brokenGrainCount / totalGrainCount) * 100
        : 0.0;

    final longPercent = totalGrainCount > 0
        ? (longGrainCount / totalGrainCount) * 100
        : 0.0;

    final mediumPercent = totalGrainCount > 0
        ? (mediumGrainCount / totalGrainCount) * 100
        : 0.0;

    final blackPercent = totalGrainCount > 0
        ? (blackCount / totalGrainCount) * 100
        : 0.0;

    final chalkyPercent = totalGrainCount > 0
        ? (chalkyCount / totalGrainCount) * 100
        : 0.0;

    final redPercent = totalGrainCount > 0
        ? (redCount / totalGrainCount) * 100
        : 0.0;

    final yellowPercent = totalGrainCount > 0
        ? (yellowCount / totalGrainCount) * 100
        : 0.0;

    final greenPercent = totalGrainCount > 0
        ? (greenCount / totalGrainCount) * 100
        : 0.0;

    final lengthWidthRatio = averageWidth > 0
        ? averageLength / averageWidth
        : 0.0;

    return {
      'brokenPercent': brokenPercent,
      'longPercent': longPercent,
      'mediumPercent': mediumPercent,
      'lengthWidthRatio': lengthWidthRatio,
      'millingGrade': classifyMillingGrade(brokenPercent),
      'grainShapeClass': classifyGrainShape(lengthWidthRatio),
      'grainLengthClass': classifyMixedLengthClass(
        longPercent: longPercent,
        mediumPercent: mediumPercent,
      ),
      'chalkinessStatus': classifyChalkinessStatus(chalkyPercent),
      'consistencyStatus': classifyConsistencyStatusSimple(
        longPercent: longPercent,
        mediumPercent: mediumPercent,
      ),
      'qualityWarnings': generateQualityWarnings(
        blackPercent: blackPercent,
        greenPercent: greenPercent,
        redPercent: redPercent,
        yellowPercent: yellowPercent,
        isParboiled: isParboiled,
      ),
    };
  }

  static String classifyMixedLengthClass({
    required double longPercent,
    required double mediumPercent,
  }) {
    if (longPercent > 80) return 'Long Grain';
    if (mediumPercent > 80) return 'Medium Grain';
    return 'Mixed';
  }

  static String classifyConsistencyStatusSimple({
    required double longPercent,
    required double mediumPercent,
  }) {
    if (longPercent > 80 || mediumPercent > 80) return 'Consistent';
    return 'Mixed';
  }
}
