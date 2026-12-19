import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesProvider extends ChangeNotifier {
  static const _notificationsKey = 'pref_notifications_enabled';
  static const _autoplayKey = 'pref_autoplay_video';
  static const _overlayKey = 'pref_show_detection_overlay';

  bool _notificationsEnabled = true;
  bool _autoplayVideo = true;
  bool _showDetectionOverlay = true;
  bool _loaded = false;

  bool get notificationsEnabled => _notificationsEnabled;
  bool get autoplayVideo => _autoplayVideo;
  bool get showDetectionOverlay => _showDetectionOverlay;
  bool get loaded => _loaded;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
      _autoplayVideo = prefs.getBool(_autoplayKey) ?? true;
      _showDetectionOverlay = prefs.getBool(_overlayKey) ?? true;
    } catch (_) {
      _notificationsEnabled = true;
      _autoplayVideo = true;
      _showDetectionOverlay = true;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    if (_notificationsEnabled == value) return;
    _notificationsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsKey, value);
  }

  Future<void> setAutoplayVideo(bool value) async {
    if (_autoplayVideo == value) return;
    _autoplayVideo = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoplayKey, value);
  }

  Future<void> setShowDetectionOverlay(bool value) async {
    if (_showDetectionOverlay == value) return;
    _showDetectionOverlay = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_overlayKey, value);
  }
}
