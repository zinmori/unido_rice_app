import 'package:flutter/material.dart';

import '../main.dart';
import '../services/model_inference_service.dart';

/// Screen displaying app information and help
class AppInfoScreen extends StatelessWidget {
  const AppInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Info')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            _buildAppHeader(),
            const SizedBox(height: 24),

            _buildSection(
              title: 'About',
              icon: Icons.info_outline_rounded,
              child: Text(
                'This app was developed as part of the UNIDO AfricaRice Quality '
                'Assessment Challenge. It uses computer vision models to provide '
                'rapid, field-level rice quality assessment for commercial rice '
                'value-chain actors in Ghana.',
                style: TextStyle(
                  height: 1.6,
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
            const SizedBox(height: 14),

            _buildSection(
              title: 'Model Information',
              icon: Icons.memory_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(
                    'Model Version',
                    ModelInferenceService.modelVersion,
                  ),
                  _buildInfoRow('Inference', 'On-device (TensorFlow Lite)'),
                  _buildInfoRow('Input Size', '224 × 224 pixels'),
                  const SizedBox(height: 10),
                  Text(
                    'The model analyzes rice grain images to determine grain count, '
                    'colour composition, kernel dimensions, and quality classifications.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            _buildSection(
              title: 'Quality Metrics',
              icon: Icons.assessment_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMetricExplanation(
                    'Milling Grade',
                    '• Premium: <5% broken\n'
                        '• Grade 1: ≤10% broken\n'
                        '• Grade 2: ≤15% broken\n'
                        '• Grade 3: ≤20% broken',
                  ),
                  _buildMetricExplanation(
                    'Grain Shape',
                    '• Bold: LWR < 2.1\n'
                        '• Medium: LWR 2.1–2.9\n'
                        '• Slender: LWR ≥ 3.0',
                  ),
                  _buildMetricExplanation(
                    'Grain Length Class',
                    '• Long/Medium/Short: >90% of one type\n'
                        '• Mixed: No dominant type',
                  ),
                  _buildMetricExplanation(
                    'Chalkiness',
                    '• Not Chalky: <20% chalky grains\n'
                        '• Chalky: ≥20% chalky grains',
                  ),
                  _buildMetricExplanation(
                    'Quality Warnings',
                    '• Black >10%: Damaged/defective grains\n'
                        '• Green >10%: Immature grains\n'
                        '• Red >10%: Red-striped grains\n'
                        '• Yellow >10%: Possible fermentation',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            _buildSection(
              title: 'How to Use',
              icon: Icons.help_outline_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStep(
                    '1',
                    'Prepare your rice sample on a blue background',
                  ),
                  _buildStep('2', 'Spread grains in a single layer'),
                  _buildStep('3', 'Ensure good lighting without shadows'),
                  _buildStep('4', 'Take a photo or select from gallery'),
                  _buildStep('5', 'Wait for automatic analysis'),
                  _buildStep('6', 'Review results and classifications'),
                ],
              ),
            ),
            const SizedBox(height: 14),

            _buildSection(
              title: 'Important Disclaimer',
              icon: Icons.warning_amber_rounded,
              isWarning: true,
              child: Text(
                'This tool is intended for indicative, field-level quality assessment '
                'only. It does NOT replace professional laboratory analysis and does '
                'NOT provide food safety certification.\n\n'
                'For official quality certification or food safety verification, '
                'please consult accredited laboratories and relevant authorities.',
                style: TextStyle(
                  height: 1.5,
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
            const SizedBox(height: 14),

            _buildSection(
              title: 'Credits',
              icon: Icons.people_outline_rounded,
              child: Text(
                '• UNIDO – United Nations Industrial Development Organization\n'
                '• AfricaRice Center\n'
                '• Zindi Community',
                style: TextStyle(
                  height: 1.8,
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
            const SizedBox(height: 24),

            Center(
              child: Text(
                'Version 1.0.0',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E4A30), Color(0xFF1B6B4A), Color(0xFF2A8C62)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.grass, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 14),
          const Text(
            'Rice Quality Assessment',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'UNIDO · AfricaRice',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
                letterSpacing: 1,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
    bool isWarning = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isWarning ? const Color(0xFFFEF3C7) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isWarning ? const Color(0xFFFDE68A) : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: isWarning
                    ? const Color(0xFFD97706)
                    : RiceQualityApp.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isWarning
                      ? const Color(0xFF92400E)
                      : RiceQualityApp.textPrimary,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              color: isWarning ? const Color(0xFFFDE68A) : Colors.grey.shade200,
              height: 1,
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricExplanation(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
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
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(String number, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: RiceQualityApp.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              description,
              style: TextStyle(
                height: 1.4,
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
