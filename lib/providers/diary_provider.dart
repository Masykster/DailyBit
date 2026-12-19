import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';

import '../domain/repositories.dart';
import '../models/diary_entry.dart';
import '../services/database_helper.dart';

class DiaryProvider with ChangeNotifier {
  DiaryProvider({
    DiaryRepository? repository,
    bool autoInit = true,
  }) : _repository = repository ?? DatabaseHelper.instance {
    if (autoInit) {
      unawaited(init());
    }
  }

  final DiaryRepository _repository;

  List<DiaryEntry> _diaryEntries = [];
  List<DiaryEntry> get diaryEntries => UnmodifiableListView(_diaryEntries);

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  Future<void> init() async {
    try {
      await _loadDiaryEntries();
    } catch (e) {
      debugPrint('DiaryProvider init error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadDiaryEntries() async {
    _diaryEntries = await _repository.readAllDiaryEntries();
  }

  Future<void> addDiaryEntry(DiaryEntry entry) async {
    await _repository.createDiaryEntry(entry);
    await _loadDiaryEntries();
    notifyListeners();
  }

  Future<void> updateDiaryEntry(DiaryEntry entry) async {
    await _repository.updateDiaryEntry(entry);
    await _loadDiaryEntries();
    notifyListeners();
  }

  Future<void> deleteDiaryEntry(int id) async {
    await _repository.deleteDiaryEntry(id);
    await _loadDiaryEntries();
    notifyListeners();
  }

  Future<void> deleteAllDiaryEntries() async {
    await _repository.deleteAllDiaryEntries();
    await _loadDiaryEntries();
    notifyListeners();
  }

  /// Refresh all data from the repository (used after offline JSON restore).
  Future<void> refreshAll() async {
    await _loadDiaryEntries();
    notifyListeners();
  }
}
