import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'avatar_file_store_stub.dart'
    if (dart.library.io) 'avatar_file_store_io.dart';

/// Local profile store managing the editable display name (default: 'Guest')
/// and compressed avatar file storage (no Base64 blobs in SharedPreferences).
class ProfileStore with ChangeNotifier {
  ProfileStore({AvatarFileStore? avatarStore})
      : _avatarStore = avatarStore ?? AvatarFileStore();

  static final ProfileStore instance = ProfileStore();

  static const String defaultDisplayName = 'Guest';
  static const String _keyDisplayName = 'displayName';
  static const String _keyLegacyPhotoBase64 = 'photoBase64';
  static const String _keyLegacyPhotoUrl = 'photoUrl';

  final AvatarFileStore _avatarStore;

  String _displayName = defaultDisplayName;
  String get displayName => _displayName;

  ImageProvider? get avatarImage => _avatarStore.imageProvider;

  bool _initialized = false;

  Future<void> init(String directory) async {
    final prefs = await SharedPreferences.getInstance();
    final storedName = prefs.getString(_keyDisplayName)?.trim();
    _displayName = (storedName != null && storedName.isNotEmpty)
        ? storedName
        : defaultDisplayName;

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

    // Clean up obsolete cloud photo URL key if present.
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

  Future<void> clearAvatar() async {
    await _avatarStore.clear();
    notifyListeners();
  }
}
