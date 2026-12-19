import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/repositories.dart';
import '../models/diary_entry.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';

class DatabaseHelper implements HabitRepository, DiaryRepository, BackupDataStore {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  static const int _dbVersion = 1;
  static const String _dbName = 'dailybit.db';
  static const String _keyMigrated = 'data_migrated_to_sqflite';

  Database? _db;

  // Lightweight web fallback (sqflite targets Android/iOS/macOS).
  final List<Habit> _webHabits = [];
  final List<HabitLog> _webLogs = [];
  final List<DiaryEntry> _webDiary = [];
  int _webNextHabitId = 1;
  int _webNextLogId = 1;
  int _webNextDiaryId = 1;

  Future<void> init([String directory = '']) async {
    if (kIsWeb) return;

    final dbFolder = directory.isNotEmpty ? directory : await getDatabasesPath();
    final dbPath = p.join(dbFolder, _dbName);

    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            subtitle TEXT NOT NULL DEFAULT '',
            iconCodePoint INTEGER NOT NULL DEFAULT 0,
            iconFontFamily TEXT NOT NULL DEFAULT 'MaterialIcons',
            colorHex INTEGER NOT NULL DEFAULT 4284009474,
            bgColorHex INTEGER NOT NULL DEFAULT 4284000000,
            isCurrentFocus INTEGER NOT NULL DEFAULT 0,
            createdAt TEXT NOT NULL DEFAULT '',
            timeOfDay TEXT NOT NULL DEFAULT 'Anytime',
            goalType TEXT NOT NULL DEFAULT 'off',
            goalValue INTEGER NOT NULL DEFAULT 0,
            scheduleDaysMask INTEGER NOT NULL DEFAULT 127,
            isArchived INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE habit_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            habitId INTEGER NOT NULL,
            date TEXT NOT NULL,
            isCompleted INTEGER NOT NULL DEFAULT 0,
            progress INTEGER NOT NULL DEFAULT 0,
            UNIQUE(habitId, date),
            FOREIGN KEY (habitId) REFERENCES habits(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('CREATE INDEX idx_habit_logs_date ON habit_logs(date)');
        await db.execute('CREATE INDEX idx_habit_logs_completed ON habit_logs(isCompleted)');
        await db.execute('CREATE INDEX idx_habit_logs_habit_date ON habit_logs(habitId, date)');

        await db.execute('''
          CREATE TABLE diary_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            dateLabel TEXT NOT NULL DEFAULT '',
            emoji TEXT NOT NULL DEFAULT '',
            emojiColorHex INTEGER NOT NULL DEFAULT 0,
            moodLevel INTEGER NOT NULL DEFAULT 3,
            title TEXT NOT NULL DEFAULT '',
            body TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('CREATE INDEX idx_diary_entries_date ON diary_entries(date)');
      },
    );

    await _migrateFromSharedPreferences();
  }

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('DatabaseHelper.init() must be called before querying.');
    }
    return db;
  }

  Future<void> _migrateFromSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyMigrated) ?? false) return;

    final oldHabits = prefs.getStringList('habits_list');
    final oldLogs = prefs.getStringList('habit_logs_list');
    final oldDiary = prefs.getStringList('diary_entries_list');

    if (oldHabits == null && oldLogs == null && oldDiary == null) {
      await prefs.setBool(_keyMigrated, true);
      return;
    }

    try {
      await _database.transaction((txn) async {
        if (oldHabits != null) {
          for (final jsonStr in oldHabits) {
            final map = json.decode(jsonStr) as Map<String, dynamic>;
            final h = Habit.fromMap(map);
            await txn.insert(
              'habits',
              h.toMap(includeId: h.id > 0),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
        if (oldLogs != null) {
          for (final jsonStr in oldLogs) {
            final map = json.decode(jsonStr) as Map<String, dynamic>;
            final l = HabitLog.fromMap(map);
            await txn.insert(
              'habit_logs',
              l.toMap(includeId: l.id > 0),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
        if (oldDiary != null) {
          for (final jsonStr in oldDiary) {
            final map = json.decode(jsonStr) as Map<String, dynamic>;
            final d = DiaryEntry.fromMap(map);
            await txn.insert(
              'diary_entries',
              d.toMap(includeId: d.id > 0),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });
    } catch (e) {
      debugPrint('Legacy SharedPreferences migration error: $e');
    }

    await prefs.setBool(_keyMigrated, true);
  }

  // ─────────────────────────── HABITS CRUD ───────────────────────────

  @override
  Future<List<Habit>> readAllHabits() async {
    if (kIsWeb) return List<Habit>.from(_webHabits);
    final rows = await _database.query('habits', orderBy: 'id ASC');
    return rows.map(Habit.fromMap).toList();
  }

  @override
  Future<Habit> createHabit(Habit habit) async {
    if (kIsWeb) {
      final created = habit.copyWith(id: _webNextHabitId++);
      _webHabits.add(created);
      return created;
    }
    final id = await _database.insert('habits', habit.toMap(includeId: false));
    return habit.copyWith(id: id);
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    if (kIsWeb) {
      final idx = _webHabits.indexWhere((h) => h.id == habit.id);
      if (idx >= 0) _webHabits[idx] = habit;
      return;
    }
    await _database.update(
      'habits',
      habit.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  @override
  Future<void> deleteHabit(int id) async {
    if (kIsWeb) {
      _webHabits.removeWhere((h) => h.id == id);
      _webLogs.removeWhere((l) => l.habitId == id);
      return;
    }
    await _database.transaction((txn) async {
      await txn.delete('habit_logs', where: 'habitId = ?', whereArgs: [id]);
      await txn.delete('habits', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<void> deleteAllHabits() async {
    if (kIsWeb) {
      _webHabits.clear();
      _webLogs.clear();
      return;
    }
    await _database.transaction((txn) async {
      await txn.delete('habit_logs');
      await txn.delete('habits');
    });
  }

  // ─────────────────────────── HABIT LOGS ───────────────────────────

  @override
  Future<List<HabitLog>> getAllCompletedLogs() async {
    if (kIsWeb) return _webLogs.where((l) => l.isCompleted).toList();
    final rows = await _database.query(
      'habit_logs',
      where: 'isCompleted = ?',
      whereArgs: [1],
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  @override
  Future<List<HabitLog>> getAllLogs() async {
    if (kIsWeb) return List<HabitLog>.from(_webLogs);
    final rows = await _database.query('habit_logs');
    return rows.map(HabitLog.fromMap).toList();
  }

  @override
  Future<List<HabitLog>> getLogsForDate(String date) async {
    if (kIsWeb) return _webLogs.where((l) => l.date == date).toList();
    final rows = await _database.query(
      'habit_logs',
      where: 'date = ?',
      whereArgs: [date],
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  @override
  Future<void> logHabitCompletion(int habitId, String date, bool isCompleted) async {
    if (kIsWeb) {
      final idx = _webLogs.indexWhere((l) => l.habitId == habitId && l.date == date);
      if (idx >= 0) {
        final prev = _webLogs[idx];
        _webLogs[idx] = HabitLog(
          id: prev.id,
          habitId: habitId,
          date: date,
          isCompleted: isCompleted,
          progress: prev.progress,
        );
      } else {
        _webLogs.add(HabitLog(id: _webNextLogId++, habitId: habitId, date: date, isCompleted: isCompleted));
      }
      return;
    }

    await _database.transaction((txn) async {
      final existing = await txn.query(
        'habit_logs',
        where: 'habitId = ? AND date = ?',
        whereArgs: [habitId, date],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await txn.update(
          'habit_logs',
          {'isCompleted': isCompleted ? 1 : 0},
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      } else {
        await txn.insert('habit_logs', {
          'habitId': habitId,
          'date': date,
          'isCompleted': isCompleted ? 1 : 0,
          'progress': 0,
        });
      }
    });
  }

  @override
  Future<void> logHabitProgress(
    int habitId,
    String date,
    int progress,
    bool isCompleted,
  ) async {
    if (kIsWeb) {
      final idx = _webLogs.indexWhere((l) => l.habitId == habitId && l.date == date);
      if (idx >= 0) {
        _webLogs[idx] = HabitLog(
          id: _webLogs[idx].id,
          habitId: habitId,
          date: date,
          isCompleted: isCompleted,
          progress: progress,
        );
      } else {
        _webLogs.add(
          HabitLog(
            id: _webNextLogId++,
            habitId: habitId,
            date: date,
            isCompleted: isCompleted,
            progress: progress,
          ),
        );
      }
      return;
    }

    await _database.insert(
      'habit_logs',
      {
        'habitId': habitId,
        'date': date,
        'isCompleted': isCompleted ? 1 : 0,
        'progress': progress,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ─────────────────────────── DIARY ENTRIES ───────────────────────────

  @override
  Future<List<DiaryEntry>> readAllDiaryEntries() async {
    if (kIsWeb) {
      final copy = List<DiaryEntry>.from(_webDiary)
        ..sort((a, b) => b.date.compareTo(a.date));
      return copy;
    }
    final rows = await _database.query('diary_entries', orderBy: 'date DESC, id DESC');
    return rows.map(DiaryEntry.fromMap).toList();
  }

  @override
  Future<DiaryEntry> createDiaryEntry(DiaryEntry entry) async {
    if (kIsWeb) {
      final created = DiaryEntry(
        id: _webNextDiaryId++,
        date: entry.date,
        dateLabel: entry.dateLabel,
        emoji: entry.emoji,
        emojiColorHex: entry.emojiColorHex,
        moodLevel: entry.moodLevel,
        title: entry.title,
        body: entry.body,
      );
      _webDiary.add(created);
      return created;
    }
    final id = await _database.insert('diary_entries', entry.toMap(includeId: false));
    return DiaryEntry(
      id: id,
      date: entry.date,
      dateLabel: entry.dateLabel,
      emoji: entry.emoji,
      emojiColorHex: entry.emojiColorHex,
      moodLevel: entry.moodLevel,
      title: entry.title,
      body: entry.body,
    );
  }

  @override
  Future<void> updateDiaryEntry(DiaryEntry entry) async {
    if (kIsWeb) {
      final idx = _webDiary.indexWhere((d) => d.id == entry.id);
      if (idx >= 0) _webDiary[idx] = entry;
      return;
    }
    await _database.update(
      'diary_entries',
      entry.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  @override
  Future<void> deleteDiaryEntry(int id) async {
    if (kIsWeb) {
      _webDiary.removeWhere((d) => d.id == id);
      return;
    }
    await _database.delete('diary_entries', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteAllDiaryEntries() async {
    if (kIsWeb) {
      _webDiary.clear();
      return;
    }
    await _database.delete('diary_entries');
  }

  // ─────────────────────────── ATOMIC BACKUP RESTORE ───────────────────────────

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<DiaryEntry> diaryEntries,
  }) async {
    if (kIsWeb) {
      _webHabits
        ..clear()
        ..addAll(habits);
      _webLogs
        ..clear()
        ..addAll(logs);
      _webDiary
        ..clear()
        ..addAll(diaryEntries);
      return;
    }

    await _database.transaction((txn) async {
      final batch = txn.batch();
      batch.delete('habit_logs');
      batch.delete('habits');
      batch.delete('diary_entries');

      for (final h in habits) {
        batch.insert('habits', h.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final l in logs) {
        batch.insert('habit_logs', l.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final d in diaryEntries) {
        batch.insert('diary_entries', d.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await batch.commit(noResult: true);
    });
  }
}
