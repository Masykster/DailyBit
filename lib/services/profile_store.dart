import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'avatar_file_store_stub.dart'
    if (dart.library.io) 'avatar_file_store_io.dart';

/// Local profile & preferences store managing:
/// - Editable display name (default: 'Guest')
/// - Compressed local JPEG avatar file (no Base64 blobs in SharedPreferences)
/// - ThemeMode preference (light / dark / system)
/// - Daily reminder toggle and custom hour/minute
class ProfileStore with ChangeNotifier {
  ProfileStore({AvatarFileStore? avatarStore})
      : _avatarStore = avatarStore ?? AvatarFileStore();

  static final ProfileStore instance = ProfileStore();

  static const String defaultDisplayName = 'Guest';
  static const String _keyDisplayName = 'displayName';
  static const String _keyThemeMode = 'themeMode';
  static const String _keyNotificationsEnabled = 'notificationsEnabled';
  static const String _keyReminderHour = 'reminderHour';
  static const String _keyReminderMinute = 'reminderMinute';
  static const String _keyLegacyPhotoBase64 = 'photoBase64';
  static const String _keyLegacyPhotoUrl = 'photoUrl';

  final AvatarFileStore _avatarStore;

  String _displayName = defaultDisplayName;
  String get displayName => _displayName;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  bool _notificationsEnabled = false;
  bool get notificationsEnabled => _notificationsEnabled;

  int _reminderHour = 8;
  int get reminderHour => _reminderHour;

  int _reminderMinute = 0;
  int get reminderMinute => _reminderMinute;

  TimeOfDay get reminderTime => TimeOfDay(hour: _reminderHour, minute: _reminderMinute);

  ImageProvider? get avatarImage => _avatarStore.imageProvider;

  bool _initialized = false;

  Future<void> init(String directory) async {
    final prefs = await SharedPreferences.getInstance();
    final storedName = prefs.getString(_keyDisplayName)?.trim();
    _displayName = (storedName != null && storedName.isNotEmpty)
        ? storedName
        : defaultDisplayName;

    _themeMode = _parseThemeMode(prefs.getString(_keyThemeMode));
    _notificationsEnabled = prefs.getBool(_keyNotificationsEnabled) ?? false;
    _reminderHour = (prefs.getInt(_keyReminderHour) ?? 8).clamp(0, 23);
    _reminderMinute = (prefs.getInt(_keyReminderMinute) ?? 0).clamp(0, 59);

    await _avatarStore.init(directory);

    // One-time migration from legacy SharedPreferences Base64 avatar to file.
    final legacyBase64 = prefs.getString(_keyLegacyPhotoBase64);
    if (legacyBase64 != null && legacyBase64.isNotEmpty) {
      try {
        if (_avatarStore.imageProvider == null) {
          final bytes = base64Decode(legacyBase64);
          await _avatarStore.saveBytes(bytes);
        }
      } catch (e) {
        debugPrint('ProfileStore legacy avatar migration failed: $e');
      } finally {
        await prefs.remove(_keyLegacyPhotoBase64);
      }
    }

    if (prefs.containsKey(_keyLegacyPhotoUrl)) {
      await prefs.remove(_keyLegacyPhotoUrl);
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> saveProfile({
    String? displayName,
    Uint8List? avatarBytes,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (displayName != null) {
      final trimmed = displayName.trim();
      _displayName = trimmed.isEmpty ? defaultDisplayName : trimmed;
      await prefs.setString(_keyDisplayName, _displayName);
    }

    if (avatarBytes != null && avatarBytes.isNotEmpty) {
      await _avatarStore.saveBytes(avatarBytes);
    }

    notifyListeners();
  }

  Future<void> saveDisplayName(String displayName) async {
    if (!_initialized) {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = displayName.trim();
      _displayName = trimmed.isEmpty ? defaultDisplayName : trimmed;
      await prefs.setString(_keyDisplayName, _displayName);
      notifyListeners();
      return;
    }
    await saveProfile(displayName: displayName);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
    notifyListeners();
  }

  Future<void> setReminderSettings({
    bool? enabled,
    int? hour,
    int? minute,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (enabled != null) {
      _notificationsEnabled = enabled;
      await prefs.setBool(_keyNotificationsEnabled, enabled);
    }
    if (hour != null) {
      _reminderHour = hour.clamp(0, 23);
      await prefs.setInt(_keyReminderHour, _reminderHour);
    }
    if (minute != null) {
      _reminderMinute = minute.clamp(0, 59);
      await prefs.setInt(_keyReminderMinute, _reminderMinute);
    }
    notifyListeners();
  }

  Future<void> clearAvatar() async {
    await _avatarStore.clear();
    notifyListeners();
  }

  ThemeMode _parseThemeMode(String? raw) {
    switch (raw) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }
}
