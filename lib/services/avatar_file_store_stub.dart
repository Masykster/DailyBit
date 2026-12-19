import 'package:flutter/painting.dart';
import 'dart:typed_data';

/// Web/fallback in-memory avatar store (never persists raw Base64 to prefs).
class AvatarFileStore {
  Uint8List? _bytes;
  ImageProvider? _cachedImage;

  Future<void> init(String directory) async {}

  ImageProvider? get imageProvider => _cachedImage;

  Future<void> saveBytes(Uint8List bytes) async {
    _bytes = bytes;
    _cachedImage = MemoryImage(_bytes!);
  }

  Future<void> clear() async {
    _bytes = null;
    _cachedImage = null;
  }
}
