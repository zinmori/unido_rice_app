import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/rice_analysis.dart';
import '../providers/app_state.dart';
import '../services/classification_service.dart';
import '../services/export_service.dart';
import 'results_screen.dart';

/// Screen displaying analysis history with export functionality
class HistoryScreen extends StatefulWidget {
  final String? highlightId;
  final bool showExport;

  const HistoryScreen({super.key, this.highlightId, this.showExport = false});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final ExportService _exportService = ExportService();
  String? _expandedId;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _expandedId = widget.highlightId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () {
              final analyses = Provider.of<AppState>(
                context,
                listen: false,
              ).analysisHistory;
              if (analyses.isNotEmpty) {
                _showBatchAverageDialog(context, analyses);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No analyses available to average'),
                  ),
                );
              }
            },
            tooltip: 'Smart Batch Average',
          ),
          IconButton(
            icon: const Icon(Icons.download_rounded),
            onPressed: _isExporting ? null : _exportHistory,
            tooltip: 'Export to CSV',
          ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, appState, _) {
          final analyses = appState.analysisHistory;

          if (appState.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (analyses.isEmpty) return _buildEmptyState();

          return Column(
            children: [
              _buildStatsHeader(analyses),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: analyses.length,
                  itemBuilder: (context, index) =>
                      _buildAnalysisCard(context, analyses[index], appState),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_rounded,
                size: 56,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Analysis History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: RiceQualityApp.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your rice quality analyses will appear here',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.camera_alt_rounded, size: 20),
              label: const Text('Start Analyzing'),
              style: ElevatedButton.styleFrom(
                backgroundColor: RiceQualityApp.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsHeader(List<RiceAnalysis> analyses) {
    final premiumCount = analyses
        .where((a) => a.millingGrade == 'Premium')
        .length;
    final grade1Count = analyses
        .where((a) => a.millingGrade == 'Grade 1')
        .length;
    final avgBroken = analyses.isNotEmpty
        ? analyses.map((a) => a.brokenPercent).reduce((a, b) => a + b) /
              analyses.length
        : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            'Total',
            analyses.length.toString(),
            Icons.assessment_outlined,
          ),
          _buildStatItem(
            'Premium',
            premiumCount.toString(),
            Icons.star_outline_rounded,
          ),
          _buildStatItem(
            'Grade 1',
            grade1Count.toString(),
            Icons.thumb_up_outlined,
          ),
          _buildStatItem(
            'Avg Broken',
            '${avgBroken.toStringAsFixed(1)}%',
            Icons.pie_chart_outline_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: RiceQualityApp.primary, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
        ),
      ],
    );
  }

  Widget _buildAnalysisCard(
    BuildContext context,
    RiceAnalysis analysis,
    AppState appState,
  ) {
    final isExpanded = _expandedId == analysis.id;
    final summary = ClassificationService.getOverallQualitySummary(analysis);
    final colorHex = ClassificationService.getQualitySummaryColour(summary);
    final color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded ? color.withOpacity(0.5) : Colors.grey.shade200,
          width: isExpanded ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 52,
                height: 52,
                child: File(analysis.imagePath).existsSync()
                    ? Image.file(File(analysis.imagePath), fit: BoxFit.cover)
                    : Container(
                        color: Colors.grey.shade100,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          size: 24,
                        ),
                      ),
              ),
            ),
            title: Row(
              children: [
                Text(
                  analysis.millingGrade,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    summary.split(' ').first,
                    style: TextStyle(
                      fontSize: 10,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  '${analysis.totalGrainCount} grains · ${analysis.brokenPercent.toStringAsFixed(1)}% broken',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatDateTime(analysis.analysisDate),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ],
            ),
            trailing: Icon(
              isExpanded
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              color: Colors.grey.shade400,
            ),
            onTap: () {
              setState(() => _expandedId = isExpanded ? null : analysis.id);
            },
          ),
          if (isExpanded) _buildExpandedDetails(context, analysis, appState),
        ],
      ),
    );
  }

  Widget _buildExpandedDetails(
    BuildContext context,
    RiceAnalysis analysis,
    AppState appState,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: Colors.grey.shade200),
          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildChip(analysis.grainShapeClass, Icons.straighten_rounded),
              _buildChip(analysis.grainLengthClass, Icons.height_rounded),
              _buildChip(analysis.chalkinessStatus, Icons.opacity_rounded),
              _buildChip(analysis.consistencyStatus, Icons.tune_rounded),
            ],
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _buildMetricBox(
                  'Chalky',
                  '${analysis.chalkyPercent.toStringAsFixed(1)}%',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricBox(
                  'L/W Ratio',
                  analysis.lengthWidthRatio.toStringAsFixed(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricBox(
                  'Length',
                  '${analysis.averageLength.toStringAsFixed(1)}mm',
                ),
              ),
            ],
          ),

          if (analysis.qualityWarnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: Color(0xFFD97706),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Warnings',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...analysis.qualityWarnings.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '• $w',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (analysis.latitude != null && analysis.longitude != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(width: 4),
                Text(
                  '${analysis.latitude!.toStringAsFixed(4)}, ${analysis.longitude!.toStringAsFixed(4)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResultsScreen(analysis: analysis),
                    ),
                  ),
                  icon: const Icon(Icons.analytics_outlined, size: 16),
                  label: const Text('View Full Report'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RiceQualityApp.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _shareAnalysis(analysis),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context, analysis, appState),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    foregroundColor: RiceQualityApp.error,
                    side: BorderSide(
                      color: RiceQualityApp.error.withOpacity(0.3),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: RiceQualityApp.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: RiceQualityApp.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: RiceQualityApp.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  void _shareAnalysis(RiceAnalysis analysis) {
    _exportService.shareAnalysisText({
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

  void _confirmDelete(
    BuildContext context,
    RiceAnalysis analysis,
    AppState appState,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Analysis'),
        content: const Text(
          'Are you sure you want to delete this analysis? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              appState.deleteAnalysis(analysis.id);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Analysis deleted')));
            },
            style: TextButton.styleFrom(foregroundColor: RiceQualityApp.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportHistory() async {
    setState(() => _isExporting = true);
    try {
      await _exportService.shareCsvFile();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: RiceQualityApp.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _showBatchAverageDialog(
    BuildContext context,
    List<RiceAnalysis> analyses,
  ) {
    if (analyses.isEmpty) return;

    // Calculate Averages
    double totalGrains = 0;
    double totalBroken = 0;
    for (var a in analyses) {
      totalGrains += a.totalGrainCount;
      totalBroken += a.brokenGrainCount;
    }

    final averageBrokenPercent = (totalBroken / totalGrains) * 100;
    final averageGrade = ClassificationService.classifyMillingGrade(
      averageBrokenPercent,
    );
    final summary = ClassificationService.getOverallQualitySummary(
      analyses.first.copyWith(millingGrade: averageGrade, qualityWarnings: []),
    ); // Fake an analysis to get the color string
    final colorHex = ClassificationService.getQualitySummaryColour(summary);
    final color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.calculate_outlined, color: RiceQualityApp.primary),
            SizedBox(width: 8),
            Text('Batch Average'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Based on ${analyses.length} saved analyses:'),
            const SizedBox(height: 16),
            _buildMetricBox(
              'Av. Broken Grains',
              '${averageBrokenPercent.toStringAsFixed(1)}%',
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estimated Bulk Grade:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    averageGrade,
                    style: TextStyle(color: color, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
