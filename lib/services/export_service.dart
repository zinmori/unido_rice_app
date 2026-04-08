import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

import 'database_service.dart';

/// Service for exporting analysis data
class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  final _databaseService = DatabaseService();

  /// Export analysis history to CSV file
  Future<File> exportToCsvFile({String? userId}) async {
    final csvContent = await _databaseService.exportToCsv(userId: userId);

    // Get temporary directory
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'rice_quality_export_$timestamp.csv';
    final filePath = '${tempDir.path}/$fileName';

    // Write CSV file
    final file = File(filePath);
    await file.writeAsString(csvContent);

    return file;
  }

  /// Share CSV file via system share sheet
  Future<void> shareCsvFile({String? userId}) async {
    final file = await exportToCsvFile(userId: userId);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Rice Quality Analysis Export',
      text: 'Rice quality analysis data exported from UNIDO AfricaRice app',
    );
  }

  /// Export single analysis to text summary
  String exportAnalysisToText(Map<String, dynamic> analysis) {
    final buffer = StringBuffer();

    buffer.writeln('=== Rice Quality Analysis Report ===');
    buffer.writeln('');
    buffer.writeln('Date: ${analysis['analysisDate']}');
    if (analysis['latitude'] != null && analysis['longitude'] != null) {
      buffer.writeln(
        'Location: ${analysis['latitude']}, ${analysis['longitude']}',
      );
    }
    buffer.writeln('Model Version: ${analysis['modelVersion']}');
    buffer.writeln('');

    buffer.writeln('--- Grain count and structure ---');
    buffer.writeln('Total Grains: ${analysis['totalGrainCount']}');
    buffer.writeln(
      'Broken Grains: ${analysis['brokenGrainCount']} (${analysis['brokenPercent']}%)',
    );
    buffer.writeln('Long Grains: ${analysis['longGrainCount']}');
    buffer.writeln('Medium Grains: ${analysis['mediumGrainCount']}');
    buffer.writeln('');

    buffer.writeln('--- Grain colour composition ---');
    buffer.writeln('Black: ${analysis['blackPercent']}%');
    buffer.writeln('Chalky: ${analysis['chalkyPercent']}%');
    buffer.writeln('Red: ${analysis['redPercent']}%');
    buffer.writeln('Yellow: ${analysis['yellowPercent']}%');
    buffer.writeln('Green: ${analysis['greenPercent']}%');
    buffer.writeln('');

    buffer.writeln('--- Kernel shape ---');
    buffer.writeln('Average Length: ${analysis['averageLength']} mm');
    buffer.writeln('Average Width: ${analysis['averageWidth']} mm');
    buffer.writeln('Length/Width Ratio: ${analysis['lengthWidthRatio']}');
    buffer.writeln('');

    buffer.writeln('--- Colour profile (CIELAB) ---');
    buffer.writeln('L* (Lightness): ${analysis['labL']}');
    buffer.writeln('a* (Green-Red): ${analysis['labA']}');
    buffer.writeln('b* (Blue-Yellow): ${analysis['labB']}');
    buffer.writeln('');

    buffer.writeln('--- Classifications ---');
    buffer.writeln('Milling Grade: ${analysis['millingGrade']}');
    buffer.writeln('Grain Shape: ${analysis['grainShapeClass']}');
    buffer.writeln('Grain Length Class: ${analysis['grainLengthClass']}');
    buffer.writeln('Chalkiness: ${analysis['chalkinessStatus']}');
    buffer.writeln('Consistency: ${analysis['consistencyStatus']}');
    buffer.writeln('');

    if ((analysis['qualityWarnings'] as List).isNotEmpty) {
      buffer.writeln('--- Quality Warnings ---');
      for (final warning in analysis['qualityWarnings']) {
        buffer.writeln('⚠️ $warning');
      }
    }

    buffer.writeln('');
    buffer.writeln('--- Disclaimer ---');
    buffer.writeln(
      'This analysis is for indicative, field-level quality assessment only.',
    );
    buffer.writeln(
      'It does not replace laboratory analysis or provide food safety certification.',
    );

    return buffer.toString();
  }

  /// Share single analysis as text
  Future<void> shareAnalysisText(Map<String, dynamic> analysis) async {
    final text = exportAnalysisToText(analysis);
    await Share.share(text, subject: 'Rice Quality Analysis Report');
  }
}
