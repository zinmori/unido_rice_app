import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../providers/app_state.dart';

/// Settings screen for app configuration
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Consumer<AppState>(
        builder: (context, appState, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              // ── Preferences ──
              _buildSectionHeader(
                appState.isFrench ? 'Préférences' : 'Preferences',
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: SwitchListTile(
                  title: Text(
                    appState.isFrench
                        ? 'Passer en anglais'
                        : 'Switch to French',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    appState.isFrench
                        ? 'Basculer l\'interface'
                        : 'Toggle application language',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                  value: appState.isFrench,
                  onChanged: (value) => appState.toggleLanguage(),
                  activeColor: RiceQualityApp.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ── Location ──
              _buildSectionHeader(
                appState.isFrench ? 'Localisation' : 'Location',
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text(
                        'Enable GPS Location',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Capture location with each analysis (optional)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      value: appState.gpsEnabled,
                      onChanged: (value) async {
                        await appState.setGpsEnabled(value);
                        if (appState.error != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(appState.error!),
                              backgroundColor: RiceQualityApp.warning,
                            ),
                          );
                          appState.clearError();
                        }
                      },
                      activeColor: RiceQualityApp.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    if (appState.gpsEnabled)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: Colors.grey.shade500,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Location will be saved with each analysis for tracking',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Profile ──
              _buildSectionHeader('Profile'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: RiceQualityApp.primary.withOpacity(
                          0.1,
                        ),
                        child: Text(
                          appState.currentUser?.name
                                  .substring(0, 1)
                                  .toUpperCase() ??
                              'U',
                          style: const TextStyle(
                            color: RiceQualityApp.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        appState.currentUser?.name ?? 'User',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        appState.currentUser?.role ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(context, '/profile'),
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    ListTile(
                      leading: Icon(
                        Icons.business_outlined,
                        color: Colors.grey.shade500,
                      ),
                      title: const Text(
                        'Organization',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        appState.currentUser?.organization ?? 'Not specified',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Data ──
              _buildSectionHeader('Data'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    FutureBuilder<int>(
                      future: appState.getAnalysisCount(),
                      builder: (context, snapshot) {
                        return ListTile(
                          leading: Icon(
                            Icons.storage_outlined,
                            color: Colors.grey.shade500,
                          ),
                          title: const Text(
                            'Stored Analyses',
                            style: TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            '${snapshot.data ?? 0} of 100 (max)',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    ListTile(
                      leading: Icon(
                        Icons.download_rounded,
                        color: Colors.grey.shade500,
                      ),
                      title: const Text(
                        'Export Data',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        'Export all analyses to CSV',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/history',
                        arguments: {'showExport': true},
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── About ──
              _buildSectionHeader('About'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.info_outline_rounded,
                        color: Colors.grey.shade500,
                      ),
                      title: const Text(
                        'App Information',
                        style: TextStyle(fontSize: 14),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(context, '/info'),
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    ListTile(
                      leading: Icon(
                        Icons.memory_rounded,
                        color: Colors.grey.shade500,
                      ),
                      title: const Text(
                        'Model Version',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        appState.modelVersion,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    ListTile(
                      leading: const Icon(
                        Icons.verified_rounded,
                        color: RiceQualityApp.primary,
                      ),
                      title: const Text(
                        'App Version',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        '1.0.0',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Footer
              Center(
                child: Column(
                  children: [
                    Text(
                      'UNIDO AfricaRice Quality Assessment',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '© 2026 UNIDO',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade500,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
