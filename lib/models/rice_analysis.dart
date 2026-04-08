/// Rice analysis result model containing all quality metrics
class RiceAnalysis {
  final String id;
  final String userId;
  final String imagePath;
  final DateTime analysisDate;
  final double? latitude;
  final double? longitude;
  final String modelVersion;

  // Grain count and structure
  final int totalGrainCount;
  final int brokenGrainCount;
  final int longGrainCount;
  final int mediumGrainCount;

  // Grain colour composition (raw counts)
  final int blackCount;
  final int chalkyCount;
  final int redCount;
  final int yellowCount;
  final int greenCount;

  // Kernel shape measurements
  final double averageLength;
  final double averageWidth;
  final double lengthWidthRatio;

  // CIELAB colour values
  final double labL; // Lightness
  final double labA; // Green-Red
  final double labB; // Blue-Yellow

  // Derived classifications
  final String millingGrade;
  final String grainShapeClass;
  final String grainLengthClass;
  final String chalkinessStatus;
  final String consistencyStatus;
  final List<String> qualityWarnings;

  RiceAnalysis({
    required this.id,
    required this.userId,
    required this.imagePath,
    required this.analysisDate,
    this.latitude,
    this.longitude,
    required this.modelVersion,
    required this.totalGrainCount,
    required this.brokenGrainCount,
    required this.longGrainCount,
    required this.mediumGrainCount,
    required this.blackCount,
    required this.chalkyCount,
    required this.redCount,
    required this.yellowCount,
    required this.greenCount,
    required this.averageLength,
    required this.averageWidth,
    required this.lengthWidthRatio,
    required this.labL,
    required this.labA,
    required this.labB,
    required this.millingGrade,
    required this.grainShapeClass,
    required this.grainLengthClass,
    required this.chalkinessStatus,
    required this.consistencyStatus,
    required this.qualityWarnings,
  });

  /// Calculate broken percentage
  double get brokenPercent =>
      totalGrainCount > 0 ? (brokenGrainCount / totalGrainCount) * 100 : 0;

  /// Calculate long grain percentage
  double get longPercent =>
      totalGrainCount > 0 ? (longGrainCount / totalGrainCount) * 100 : 0;

  /// Calculate medium grain percentage
  double get mediumPercent =>
      totalGrainCount > 0 ? (mediumGrainCount / totalGrainCount) * 100 : 0;

  /// Calculate black percentage
  double get blackPercent =>
      totalGrainCount > 0 ? (blackCount / totalGrainCount) * 100 : 0;

  /// Calculate chalky percentage
  double get chalkyPercent =>
      totalGrainCount > 0 ? (chalkyCount / totalGrainCount) * 100 : 0;

  /// Calculate red percentage
  double get redPercent =>
      totalGrainCount > 0 ? (redCount / totalGrainCount) * 100 : 0;

  /// Calculate yellow percentage
  double get yellowPercent =>
      totalGrainCount > 0 ? (yellowCount / totalGrainCount) * 100 : 0;

  /// Calculate green percentage
  double get greenPercent =>
      totalGrainCount > 0 ? (greenCount / totalGrainCount) * 100 : 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'image_path': imagePath,
      'analysis_date': analysisDate.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'model_version': modelVersion,
      'total_grain_count': totalGrainCount,
      'broken_grain_count': brokenGrainCount,
      'long_grain_count': longGrainCount,
      'medium_grain_count': mediumGrainCount,
      'black_count': blackCount,
      'chalky_count': chalkyCount,
      'red_count': redCount,
      'yellow_count': yellowCount,
      'green_count': greenCount,
      'average_length': averageLength,
      'average_width': averageWidth,
      'length_width_ratio': lengthWidthRatio,
      'lab_l': labL,
      'lab_a': labA,
      'lab_b': labB,
      'milling_grade': millingGrade,
      'grain_shape_class': grainShapeClass,
      'grain_length_class': grainLengthClass,
      'chalkiness_status': chalkinessStatus,
      'consistency_status': consistencyStatus,
      'quality_warnings': qualityWarnings.join('|'),
    };
  }

  factory RiceAnalysis.fromMap(Map<String, dynamic> map) {
    return RiceAnalysis(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      imagePath: map['image_path'] as String,
      analysisDate: DateTime.parse(map['analysis_date'] as String),
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      modelVersion: map['model_version'] as String,
      totalGrainCount: map['total_grain_count'] as int,
      brokenGrainCount: map['broken_grain_count'] as int,
      longGrainCount: map['long_grain_count'] as int,
      mediumGrainCount: map['medium_grain_count'] as int,
      blackCount: map['black_count'] as int,
      chalkyCount: map['chalky_count'] as int,
      redCount: map['red_count'] as int,
      yellowCount: map['yellow_count'] as int,
      greenCount: map['green_count'] as int,
      averageLength: map['average_length'] as double,
      averageWidth: map['average_width'] as double,
      lengthWidthRatio: map['length_width_ratio'] as double,
      labL: map['lab_l'] as double,
      labA: map['lab_a'] as double,
      labB: map['lab_b'] as double,
      millingGrade: map['milling_grade'] as String,
      grainShapeClass: map['grain_shape_class'] as String,
      grainLengthClass: map['grain_length_class'] as String,
      chalkinessStatus: map['chalkiness_status'] as String,
      consistencyStatus: map['consistency_status'] as String,
      qualityWarnings: (map['quality_warnings'] as String).isEmpty
          ? []
          : (map['quality_warnings'] as String).split('|'),
    );
  }

  /// Convert to CSV row
  String toCsvRow() {
    return [
      id,
      totalGrainCount,
      brokenGrainCount,
      longGrainCount,
      mediumGrainCount,
      blackCount,
      chalkyCount,
      redCount,
      yellowCount,
      greenCount,
      averageLength.toStringAsFixed(2),
      averageWidth.toStringAsFixed(2),
      lengthWidthRatio.toStringAsFixed(2),
      labL.toStringAsFixed(2),
      labA.toStringAsFixed(2),
      labB.toStringAsFixed(2),
    ].join(',');
  }

  /// CSV header row strictly matching Zindi SampleSubmission.csv
  static String get csvHeader => [
    'ID',
    'Count',
    'Broken_Count',
    'Long_Count',
    'Medium_Count',
    'Black_Count',
    'Chalky_Count',
    'Red_Count',
    'Yellow_Count',
    'Green_Count',
    'WK_Length_Average',
    'WK_Width_Average',
    'WK_LW_Ratio_Average',
    'Average_L',
    'Average_a',
    'Average_b',
  ].join(',');

  /// Create a copy of the object with some fields replaced
  RiceAnalysis copyWith({
    String? id,
    String? userId,
    String? imagePath,
    DateTime? analysisDate,
    double? latitude,
    double? longitude,
    String? modelVersion,
    int? totalGrainCount,
    int? brokenGrainCount,
    double? brokenPercent,
    int? longGrainCount,
    int? mediumGrainCount,
    int? blackCount,
    double? blackPercent,
    int? chalkyCount,
    double? chalkyPercent,
    int? redCount,
    double? redPercent,
    int? yellowCount,
    double? yellowPercent,
    int? greenCount,
    double? greenPercent,
    double? averageLength,
    double? averageWidth,
    double? lengthWidthRatio,
    double? labL,
    double? labA,
    double? labB,
    String? millingGrade,
    String? grainShapeClass,
    String? grainLengthClass,
    String? chalkinessStatus,
    String? consistencyStatus,
    List<String>? qualityWarnings,
  }) {
    return RiceAnalysis(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      imagePath: imagePath ?? this.imagePath,
      analysisDate: analysisDate ?? this.analysisDate,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      modelVersion: modelVersion ?? this.modelVersion,
      totalGrainCount: totalGrainCount ?? this.totalGrainCount,
      brokenGrainCount: brokenGrainCount ?? this.brokenGrainCount,
      longGrainCount: longGrainCount ?? this.longGrainCount,
      mediumGrainCount: mediumGrainCount ?? this.mediumGrainCount,
      blackCount: blackCount ?? this.blackCount,
      chalkyCount: chalkyCount ?? this.chalkyCount,
      redCount: redCount ?? this.redCount,
      yellowCount: yellowCount ?? this.yellowCount,
      greenCount: greenCount ?? this.greenCount,
      averageLength: averageLength ?? this.averageLength,
      averageWidth: averageWidth ?? this.averageWidth,
      lengthWidthRatio: lengthWidthRatio ?? this.lengthWidthRatio,
      labL: labL ?? this.labL,
      labA: labA ?? this.labA,
      labB: labB ?? this.labB,
      millingGrade: millingGrade ?? this.millingGrade,
      grainShapeClass: grainShapeClass ?? this.grainShapeClass,
      grainLengthClass: grainLengthClass ?? this.grainLengthClass,
      chalkinessStatus: chalkinessStatus ?? this.chalkinessStatus,
      consistencyStatus: consistencyStatus ?? this.consistencyStatus,
      qualityWarnings: qualityWarnings ?? this.qualityWarnings,
    );
  }
}
