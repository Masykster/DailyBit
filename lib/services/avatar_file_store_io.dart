import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/painting.dart';

/// Native file-backed avatar store keeping compressed JPEG bytes on disk
/// instead of loading Base64 strings into SharedPreferences at startup.
class AvatarFileStore {
  File? _file;
  ImageProvider? _cachedImage;

  Future<void> init(String directory) async {
    if (directory.isEmpty) return;
    _file = File('$directory/profile_avatar.jpg');
    if (await _file!.exists()) {
      _cachedImage = FileImage(_file!);
    } else {
      _cachedImage = null;
    }
  }

  ImageProvider? get imageProvider => _cachedImage;

  Future<void> saveBytes(Uint8List bytes) async {
    final file = _file;
    if (file == null) return;
    final previous = _cachedImage;
    if (previous != null) {
      await previous.evict();
    }
    await file.writeAsBytes(bytes, flush: true);
    _cachedImage = FileImage(file);
  }

  Future<void> clear() async {
    final file = _file;
    final previous = _cachedImage;
    if (previous != null) {
      await previous.evict();
    }
    _cachedImage = null;
    if (file != null && await file.exists()) {
      await file.delete();
    }
  }
}
