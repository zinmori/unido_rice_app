import 'dart:io';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/rice_analysis.dart';
import '../services/classification_service.dart';
import '../services/export_service.dart';
import '../services/pdf_export_service.dart';
import 'main_shell.dart';

/// Screen displaying rice quality analysis results – Summary-First design
class ResultsScreen extends StatefulWidget {
  final RiceAnalysis analysis;

  const ResultsScreen({super.key, required this.analysis});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _showDetailedMetrics = false;

  @override
  Widget build(BuildContext context) {
    final analysis = widget.analysis;
    final overallSummary = ClassificationService.getOverallQualitySummary(
      analysis,
    );
    final summaryColor = Color(
      int.parse(
        ClassificationService.getQualitySummaryColour(
          overallSummary,
        ).replaceFirst('#', '0xFF'),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MainShell()),
            (route) => false,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Generating PDF Report...')),
              );
              await PdfExportService().sharePdf(analysis);
            },
            tooltip: 'Export as PDF',
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _shareResults,
            tooltip: 'Share Text Results',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Hero summary card ──
            _buildHeroSummary(overallSummary, summaryColor),
            const SizedBox(height: 20),

            // ── Plain-language classifications ──
            _buildClassificationChips(),
            const SizedBox(height: 20),

            // ── Quick metrics grid ──
            _buildQuickResultsGrid(),
            const SizedBox(height: 20),

            // ── Quality warnings ──
            if (analysis.qualityWarnings.isNotEmpty) ...[
              _buildWarningsSection(),
              const SizedBox(height: 20),
            ],

            // ── Detailed metrics toggle ──
            _buildDetailedToggle(),
            if (_showDetailedMetrics) ...[
              const SizedBox(height: 16),
              _buildDetailedMetrics(),
            ],

            const SizedBox(height: 20),

            // ── Image preview ──
            _buildImagePreview(),
            const SizedBox(height: 16),

            // ── Metadata ──
            _buildMetadataSection(),
            const SizedBox(height: 24),

            // ── Actions ──
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  // ─────────── Hero Summary ───────────
  Widget _buildHeroSummary(String summary, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.85), color],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(_getSummaryIcon(summary), size: 44, color: Colors.white),
          const SizedBox(height: 14),
          Text(
            summary,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.analysis.millingGrade,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getSummaryIcon(String summary) {
    switch (summary) {
      case 'Excellent Quality':
        return Icons.star_rounded;
      case 'Good Quality':
        return Icons.thumb_up_rounded;
      case 'Acceptable Quality':
        return Icons.check_circle_rounded;
      default:
        return Icons.warning_rounded;
    }
  }

  // ─────────── Classification Chips ───────────
  Widget _buildClassificationChips() {
    final analysis = widget.analysis;
    return Container(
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
                Icons.category_rounded,
                color: RiceQualityApp.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'At a Glance',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: RiceQualityApp.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                analysis.grainShapeClass,
                Icons.straighten_rounded,
                'Shape',
              ),
              _chip(analysis.grainLengthClass, Icons.height_rounded, 'Length'),
              _chip(analysis.chalkinessStatus, Icons.opacity_rounded, 'Chalky'),
              _chip(
                analysis.consistencyStatus,
                Icons.tune_rounded,
                'Consistency',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String value, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: RiceQualityApp.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: RiceQualityApp.primary),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: RiceQualityApp.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────── Quick Results Grid ───────────
  Widget _buildQuickResultsGrid() {
    final analysis = widget.analysis;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        _buildResultTile(
          label: 'Total Grains',
          value: analysis.totalGrainCount.toString(),
          icon: Icons.grain_rounded,
          color: RiceQualityApp.primary,
        ),
        _buildResultTile(
          label: 'Broken',
          value: '${analysis.brokenPercent.toStringAsFixed(1)}%',
          icon: Icons.broken_image_outlined,
          color: RiceQualityApp.error,
        ),
        _buildResultTile(
          label: 'Chalky',
          value: '${analysis.chalkyPercent.toStringAsFixed(1)}%',
          icon: Icons.opacity_rounded,
          color: const Color(0xFF6B7280),
        ),
        _buildResultTile(
          label: 'L/W Ratio',
          value: analysis.lengthWidthRatio.toStringAsFixed(2),
          icon: Icons.straighten_rounded,
          color: RiceQualityApp.info,
        ),
      ],
    );
  }

  Widget _buildResultTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────── Warnings ───────────
  Widget _buildWarningsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFD97706),
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Quality Alerts',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF92400E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...widget.analysis.qualityWarnings.map(
            (warning) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD97706),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      warning,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────── Detailed Toggle ───────────
  Widget _buildDetailedToggle() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () =>
            setState(() => _showDetailedMetrics = !_showDetailedMetrics),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.science_outlined,
                    size: 18,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Detailed Metrics',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ],
              ),
              AnimatedRotation(
                turns: _showDetailedMetrics ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  Icons.expand_more_rounded,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────── Detailed Metrics ───────────
  Widget _buildDetailedMetrics() {
    final analysis = widget.analysis;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMetricSection('Grain count and structure', [
            _buildMetricRow(
              'Total Grains',
              analysis.totalGrainCount.toString(),
            ),
            _buildMetricRow(
              'Broken Grains',
              analysis.brokenGrainCount.toString(),
            ),
            _buildMetricRow(
              'Long Grains',
              '${analysis.longGrainCount} (${analysis.longPercent.toStringAsFixed(1)}%)',
            ),
            _buildMetricRow(
              'Medium Grains',
              '${analysis.mediumGrainCount} (${analysis.mediumPercent.toStringAsFixed(1)}%)',
            ),
          ]),
          _divider(),

          _buildMetricSection('Grain colour composition', [
            _buildMetricRow(
              'Black',
              '${analysis.blackCount} (${analysis.blackPercent.toStringAsFixed(2)}%)',
            ),
            _buildMetricRow(
              'Chalky',
              '${analysis.chalkyCount} (${analysis.chalkyPercent.toStringAsFixed(2)}%)',
            ),
            _buildMetricRow(
              'Red',
              '${analysis.redCount} (${analysis.redPercent.toStringAsFixed(2)}%)',
            ),
            _buildMetricRow(
              'Yellow',
              '${analysis.yellowCount} (${analysis.yellowPercent.toStringAsFixed(2)}%)',
            ),
            _buildMetricRow(
              'Green',
              '${analysis.greenCount} (${analysis.greenPercent.toStringAsFixed(2)}%)',
            ),
          ]),
          _divider(),

          _buildMetricSection('Kernel shape', [
            _buildMetricRow(
              'Average Length',
              '${analysis.averageLength.toStringAsFixed(2)} mm',
            ),
            _buildMetricRow(
              'Average Width',
              '${analysis.averageWidth.toStringAsFixed(2)} mm',
            ),
            _buildMetricRow(
              'L/W Ratio',
              analysis.lengthWidthRatio.toStringAsFixed(2),
            ),
          ]),
          _divider(),

          _buildMetricSection('Colour profile (CIELAB)', [
            _buildMetricRow('L (Lightness)', analysis.labL.toStringAsFixed(2)),
            _buildMetricRow('a (Green‑Red)', analysis.labA.toStringAsFixed(2)),
            _buildMetricRow(
              'b (Blue‑Yellow)',
              analysis.labB.toStringAsFixed(2),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Divider(color: Colors.grey.shade200, height: 1),
  );

  Widget _buildMetricSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: RiceQualityApp.primary,
          ),
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    );
  }

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ─────────── Image Preview ───────────
  Widget _buildImagePreview() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  Icons.image_outlined,
                  color: RiceQualityApp.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Analyzed Image',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.file(
              File(widget.analysis.imagePath),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: Colors.grey.shade100,
                child: const Center(
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    size: 40,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────── Metadata ───────────
  Widget _buildMetadataSection() {
    final analysis = widget.analysis;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _buildMetadataRow(
            Icons.access_time_rounded,
            'Date',
            _formatDateTime(analysis.analysisDate),
          ),
          if (analysis.latitude != null && analysis.longitude != null)
            _buildMetadataRow(
              Icons.location_on_outlined,
              'Location',
              '${analysis.latitude!.toStringAsFixed(4)}, ${analysis.longitude!.toStringAsFixed(4)}',
            ),
          _buildMetadataRow(
            Icons.memory_rounded,
            'Model',
            analysis.modelVersion,
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────── Action Buttons ───────────
  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () => Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MainShell()),
            (route) => false,
          ),
          icon: const Icon(Icons.home_rounded, size: 20),
          label: const Text('Back to Home'),
          style: ElevatedButton.styleFrom(
            backgroundColor: RiceQualityApp.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.camera_alt_rounded, size: 20),
          label: const Text('New Analysis'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────── Share ───────────
  void _shareResults() {
    final exportService = ExportService();
    final analysis = widget.analysis;

    exportService.shareAnalysisText({
      'analysisDate': _formatDateTime(analysis.analysisDate),
      'latitude': analysis.latitude,
      'longitude': analysis.longitude,
      'modelVersion': analysis.modelVersion,
      'totalGrainCount': analysis.totalGrainCount,
      'brokenGrainCount': analysis.brokenGrainCount,
      'brokenPercent': analysis.brokenPercent.toStringAsFixed(2),
      'longGrainCount': analysis.longGrainCount,
      'mediumGrainCount': analysis.mediumGrainCount,
      'blackPercent': analysis.blackPercent.toStringAsFixed(2),
      'chalkyPercent': analysis.chalkyPercent.toStringAsFixed(2),
      'redPercent': analysis.redPercent.toStringAsFixed(2),
      'yellowPercent': analysis.yellowPercent.toStringAsFixed(2),
      'greenPercent': analysis.greenPercent.toStringAsFixed(2),
      'averageLength': analysis.averageLength.toStringAsFixed(2),
      'averageWidth': analysis.averageWidth.toStringAsFixed(2),
      'lengthWidthRatio': analysis.lengthWidthRatio.toStringAsFixed(2),
      'labL': analysis.labL.toStringAsFixed(2),
      'labA': analysis.labA.toStringAsFixed(2),
      'labB': analysis.labB.toStringAsFixed(2),
      'millingGrade': analysis.millingGrade,
      'grainShapeClass': analysis.grainShapeClass,
      'grainLengthClass': analysis.grainLengthClass,
      'chalkinessStatus': analysis.chalkinessStatus,
      'consistencyStatus': analysis.consistencyStatus,
      'qualityWarnings': analysis.qualityWarnings,
    });
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
