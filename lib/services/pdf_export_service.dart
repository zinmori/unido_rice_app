import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

import '../models/rice_analysis.dart';

class PdfExportService {
  static final PdfExportService _instance = PdfExportService._internal();
  factory PdfExportService() => _instance;
  PdfExportService._internal();

  Future<void> sharePdf(RiceAnalysis analysis) async {
    final pdf = pw.Document();

    // Add page
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeader(),
            pw.SizedBox(height: 20),
            _buildReportInfo(analysis),
            pw.SizedBox(height: 20),
            _buildSummaryBox(analysis),
            pw.SizedBox(height: 20),
            _buildDetailedMetrics(analysis),
          ];
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'AfricaRice_Report_${analysis.id.substring(0, 6)}.pdf',
    );
  }

  pw.Widget _buildHeader() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'UNIDO & AfricaRice',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.green800,
              ),
            ),
            pw.Text(
              'Quality Assessment Laboratory Report',
              style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
            ),
          ],
        ),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.green800, width: 2),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Text(
            'OFFICIAL',
            style: pw.TextStyle(
              color: PdfColors.green800,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildReportInfo(RiceAnalysis analysis) {
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Report ID: ${analysis.id}'),
          pw.Text('Date: ${dateFormat.format(analysis.analysisDate)}'),
          if (analysis.latitude != null)
            pw.Text(
              'Location: ${analysis.latitude?.toStringAsFixed(4)}, ${analysis.longitude?.toStringAsFixed(4)}',
            ),
          pw.Text('Model Version: ${analysis.modelVersion}'),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryBox(RiceAnalysis analysis) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.green500, width: 2),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('Milling Grade', analysis.millingGrade),
          _summaryItem('Shape', analysis.grainShapeClass),
          _summaryItem('Length', analysis.grainLengthClass),
          _summaryItem('Total Grains', analysis.totalGrainCount.toString()),
        ],
      ),
    );
  }

  pw.Widget _summaryItem(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.green800,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildDetailedMetrics(RiceAnalysis analysis) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '15 Standard Parameters',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          children: [
            _tableRow('Total Grain Count', analysis.totalGrainCount.toString()),
            _tableRow(
              'Broken Count',
              '${analysis.brokenGrainCount} (${analysis.brokenPercent.toStringAsFixed(1)}%)',
            ),
            _tableRow('Long Count', '${analysis.longGrainCount}'),
            _tableRow('Medium Count', '${analysis.mediumGrainCount}'),
            _tableRow('Black Count (Defective)', '${analysis.blackCount}'),
            _tableRow('Chalky Count', '${analysis.chalkyCount}'),
            _tableRow('Red Count (Stripes)', '${analysis.redCount}'),
            _tableRow('Yellow Count (Fermented)', '${analysis.yellowCount}'),
            _tableRow('Green Count (Immature)', '${analysis.greenCount}'),
            _tableRow(
              'Average Length',
              '${analysis.averageLength.toStringAsFixed(2)} mm',
            ),
            _tableRow(
              'Average Width',
              '${analysis.averageWidth.toStringAsFixed(2)} mm',
            ),
            _tableRow(
              'Length/Width Ratio',
              analysis.lengthWidthRatio.toStringAsFixed(2),
            ),
            _tableRow(
              'CIELAB - L (Lightness)',
              analysis.labL.toStringAsFixed(2),
            ),
            _tableRow(
              'CIELAB - a (Red-Green)',
              analysis.labA.toStringAsFixed(2),
            ),
            _tableRow(
              'CIELAB - b (Yellow-Blue)',
              analysis.labB.toStringAsFixed(2),
            ),
          ],
        ),
      ],
    );
  }

  pw.TableRow _tableRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            label,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(value)),
      ],
    );
  }
}
