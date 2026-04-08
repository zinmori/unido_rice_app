import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/services.dart';

/// Main application state provider
class AppState extends ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  final ModelInferenceService _modelService = ModelInferenceService();
  final LocationService _locationService = LocationService();

  UserProfile? _currentUser;
  List<RiceAnalysis> _analysisHistory = [];
  bool _isLoading = false;
  String? _error;
  bool _gpsEnabled = false;
  bool _hasAcceptedDisclaimer = false;
  String _analysisStatus = '';
  double _analysisProgress = 0.0;
  bool _isFrench = false;

  // Getters
  UserProfile? get currentUser => _currentUser;
  List<RiceAnalysis> get analysisHistory => _analysisHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get gpsEnabled => _gpsEnabled;
  bool get hasAcceptedDisclaimer => _hasAcceptedDisclaimer;
  bool get isLoggedIn => _currentUser != null;
  String get modelVersion => ModelInferenceService.modelVersion;
  bool get isUsingRealModel => _modelService.isUsingRealModel;
  String get analysisStatus => _analysisStatus;
  double get analysisProgress => _analysisProgress;
  bool get isFrench => _isFrench;

  /// Initialize the app state
  Future<void> initialize() async {
    _setLoading(true);
    try {
      // Initialize model
      await _modelService.initialize();

      // Load current user
      _currentUser = await _databaseService.getCurrentUser();

      // Load GPS and Language preference
      final prefs = await SharedPreferences.getInstance();
      _gpsEnabled = prefs.getBool('gps_enabled') ?? false;
      _isFrench = prefs.getBool('is_french') ?? false;

      // Check disclaimer acceptance
      if (_currentUser != null) {
        _hasAcceptedDisclaimer = _currentUser!.hasAcceptedDisclaimer;
        // Load analysis history
        await _loadAnalysisHistory();
      }
    } catch (e) {
      _error = 'Failed to initialize app: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Create a new user profile
  Future<bool> createUserProfile({
    required String name,
    required String username,
    required String role,
    String? organization,
  }) async {
    _setLoading(true);
    _error = null;

    try {
      final profile = UserProfile(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        username: username,
        role: role,
        organization: organization,
        createdAt: DateTime.now(),
        hasAcceptedDisclaimer: false,
      );

      await _databaseService.insertUserProfile(profile);
      _currentUser = profile;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to create profile: $e';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Accept the disclaimer
  Future<void> acceptDisclaimer() async {
    if (_currentUser == null) return;

    await _databaseService.updateDisclaimerAcceptance(_currentUser!.id, true);
    _currentUser = _currentUser!.copyWith(hasAcceptedDisclaimer: true);
    _hasAcceptedDisclaimer = true;
    notifyListeners();
  }

  /// Update GPS preference
  Future<void> setGpsEnabled(bool enabled) async {
    if (enabled) {
      // Request permission if enabling
      final hasPermission = await _locationService.requestLocationPermission();
      if (!hasPermission) {
        _error = 'Location permission denied';
        notifyListeners();
        return;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('gps_enabled', enabled);
    _gpsEnabled = enabled;
    notifyListeners();
  }

  /// Toggle Language
  Future<void> toggleLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _isFrench = !_isFrench;
    await prefs.setBool('is_french', _isFrench);
    notifyListeners();
  }

  /// Load analysis history
  Future<void> _loadAnalysisHistory() async {
    if (_currentUser == null) return;

    _analysisHistory = await _databaseService.getAnalysisHistory(
      userId: _currentUser!.id,
    );
    notifyListeners();
  }

  /// Refresh analysis history
  Future<void> refreshHistory() async {
    await _loadAnalysisHistory();
  }

  /// Run analysis on an image
  Future<RiceAnalysis?> analyzeImage(
    String imagePath, {
    String riceType = 'White',
  }) async {
    if (_currentUser == null) {
      _error = 'User not logged in';
      notifyListeners();
      return null;
    }

    _setLoading(true);
    _error = null;
    _analysisStatus = 'Preparing analysis...';
    _analysisProgress = 0.0;
    notifyListeners();

    try {
      // Get location if enabled
      double? latitude;
      double? longitude;

      if (_gpsEnabled) {
        final position = await _locationService.getCurrentPosition();
        if (position != null) {
          latitude = position.latitude;
          longitude = position.longitude;
        }
      }

      // Save image to app directory
      final savedImagePath = await _modelService.saveImageToAppDirectory(
        imagePath,
      );

      // Run inference
      final analysis = await _modelService.runInference(
        imagePath: savedImagePath,
        userId: _currentUser!.id,
        riceType: riceType,
        latitude: latitude,
        longitude: longitude,
        onProgress: (status, progress) {
          _analysisStatus = status;
          _analysisProgress = progress;
          notifyListeners();
        },
      );

      // Save to database
      await _databaseService.insertAnalysis(analysis);

      // Refresh history
      await _loadAnalysisHistory();

      return analysis;
    } catch (e) {
      _error = 'Analysis failed: $e';
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Delete an analysis
  Future<void> deleteAnalysis(String id) async {
    await _databaseService.deleteAnalysis(id);
    await _loadAnalysisHistory();
  }

  /// Get analysis count
  Future<int> getAnalysisCount() async {
    if (_currentUser == null) return 0;
    return await _databaseService.getAnalysisCount(userId: _currentUser!.id);
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Update user profile
  Future<bool> updateUserProfile({
    String? name,
    String? role,
    String? organization,
  }) async {
    if (_currentUser == null) return false;

    _setLoading(true);
    try {
      final updated = _currentUser!.copyWith(
        name: name ?? _currentUser!.name,
        role: role ?? _currentUser!.role,
        organization: organization ?? _currentUser!.organization,
      );

      await _databaseService.updateUserProfile(updated);
      _currentUser = updated;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update profile: $e';
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
