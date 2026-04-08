import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../providers/app_state.dart';
import '../models/user_profile.dart';
import 'disclaimer_screen.dart';

/// Screen for creating or editing user profile
class ProfileScreen extends StatefulWidget {
  final bool isEditing;

  const ProfileScreen({super.key, this.isEditing = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _organizationController = TextEditingController();

  String _selectedRole = UserProfile.availableRoles.first;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      final appState = context.read<AppState>();
      final user = appState.currentUser;
      if (user != null) {
        _nameController.text = user.name;
        _usernameController.text = user.username;
        _organizationController.text = user.organization ?? '';
        _selectedRole = user.role;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _organizationController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final appState = context.read<AppState>();

    bool success;
    if (widget.isEditing) {
      success = await appState.updateUserProfile(
        name: _nameController.text.trim(),
        role: _selectedRole,
        organization: _organizationController.text.trim().isEmpty
            ? null
            : _organizationController.text.trim(),
      );
    } else {
      success = await appState.createUserProfile(
        name: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        role: _selectedRole,
        organization: _organizationController.text.trim().isEmpty
            ? null
            : _organizationController.text.trim(),
      );
    }

    setState(() => _isSubmitting = false);

    if (success && mounted) {
      if (widget.isEditing) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DisclaimerScreen()),
        );
      }
    } else if (mounted && appState.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appState.error!),
          backgroundColor: RiceQualityApp.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.isEditing
          ? AppBar(title: const Text('Edit Profile'))
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Header for new profiles ──
                if (!widget.isEditing) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: RiceQualityApp.primary.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.grass,
                      size: 56,
                      color: RiceQualityApp.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Welcome to\nRice Quality Assessment',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: RiceQualityApp.textPrimary,
                      letterSpacing: -0.3,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your profile to get started',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 36),
                ],

                // ── Name field ──
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name *',
                    prefixIcon: Icon(
                      Icons.person_outline,
                      color: RiceQualityApp.primary,
                    ),
                    helperText: 'Enter your full name',
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your name';
                    }
                    if (value.trim().length < 2) {
                      return 'Name must be at least 2 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ── Username (new profiles only) ──
                if (!widget.isEditing) ...[
                  TextFormField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username *',
                      prefixIcon: Icon(
                        Icons.alternate_email,
                        color: RiceQualityApp.primary,
                      ),
                      helperText: 'Choose a unique username',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a username';
                      }
                      if (value.trim().length < 3) {
                        return 'Username must be at least 3 characters';
                      }
                      if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
                        return 'Letters, numbers, and underscores only';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Role dropdown ──
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role *',
                    prefixIcon: Icon(
                      Icons.work_outline,
                      color: RiceQualityApp.primary,
                    ),
                  ),
                  items: UserProfile.availableRoles.map((role) {
                    return DropdownMenuItem(value: role, child: Text(role));
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedRole = value);
                  },
                ),
                const SizedBox(height: 16),

                // ── Organization (optional) ──
                TextFormField(
                  controller: _organizationController,
                  decoration: const InputDecoration(
                    labelText: 'Organization (Optional)',
                    prefixIcon: Icon(
                      Icons.business_outlined,
                      color: RiceQualityApp.primary,
                    ),
                    helperText: 'Company or organization name',
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 36),

                // ── Submit ──
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RiceQualityApp.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          widget.isEditing ? 'Save Changes' : 'Continue',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
