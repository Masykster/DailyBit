import 'dart:convert';

import '../domain/repositories.dart';
import '../models/diary_entry.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import 'profile_store.dart';

class BackupImportSummary {
  const BackupImportSummary({
    required this.habitsCount,
    required this.logsCount,
    required this.diaryEntriesCount,
  });

  final int habitsCount;
  final int logsCount;
  final int diaryEntriesCount;
}

/// Offline JSON export/import module with strict validation and atomic restore.
class BackupService {
  BackupService({
    required HabitRepository habitRepository,
    required DiaryRepository diaryRepository,
    required BackupDataStore dataStore,
    required ProfileStore profileStore,
  })  : _habitRepository = habitRepository,
        _diaryRepository = diaryRepository,
        _dataStore = dataStore,
        _profileStore = profileStore;

  static const int schemaVersion = 1;
  static const int maxBackupBytes = 10 * 1024 * 1024; // 10 MB

  final HabitRepository _habitRepository;
  final DiaryRepository _diaryRepository;
  final BackupDataStore _dataStore;
  final ProfileStore _profileStore;

  Future<String> exportToJsonString() async {
    final habits = await _habitRepository.readAllHabits();
    final logs = await _habitRepository.getAllLogs();
    final diaryEntries = await _diaryRepository.readAllDiaryEntries();

    final payload = <String, Object?>{
      'version': schemaVersion,
      'app': 'DailyBit',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'profile': <String, Object?>{
        'displayName': _profileStore.displayName,
      },
      'habits': habits.map(_habitToJson).toList(),
      'habitLogs': logs.map(_logToJson).toList(),
      'diaryEntries': diaryEntries.map(_diaryToJson).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<BackupImportSummary> importFromJsonString(String rawJson) async {
    final byteLength = utf8.encode(rawJson).length;
    if (byteLength > maxBackupBytes) {
      throw const FormatException('Backup file exceeds 10 MB limit.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const FormatException('Invalid JSON format.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }

    final version = decoded['version'];
    if (version is! int || version != schemaVersion) {
      throw FormatException('Unsupported backup version: $version');
    }

    final habitsRaw = _requireList(decoded, 'habits');
    final logsRaw = _requireList(decoded, 'habitLogs');
    final diaryRaw = _requireList(decoded, 'diaryEntries');

    final habits = _parseHabits(habitsRaw);
    final validHabitIds = habits.map((h) => h.id).toSet();
    final logs = _parseLogs(logsRaw, validHabitIds);
    final diaryEntries = _parseDiaryEntries(diaryRaw);

    await _dataStore.replaceAllData(
      habits: habits,
      logs: logs,
      diaryEntries: diaryEntries,
    );

    final profileRaw = decoded['profile'];
    if (profileRaw is Map<String, dynamic>) {
      final name = profileRaw['displayName'];
      if (name is String) {
        await _profileStore.saveDisplayName(name);
      }
    }

    return BackupImportSummary(
      habitsCount: habits.length,
      logsCount: logs.length,
      diaryEntriesCount: diaryEntries.length,
    );
  }

  List<dynamic> _requireList(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! List<dynamic>) {
      throw FormatException('Field "$key" must be a JSON array.');
    }
    return value;
  }

  List<Habit> _parseHabits(List<dynamic> rawList) {
    final seenIds = <int>{};
    var nextFallbackId = 1;
    final result = <Habit>[];

    for (final item in rawList) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Each habit entry must be an object.');
      }
      var id = _asInt(item['id'], fallback: nextFallbackId);
      while (id <= 0 || seenIds.contains(id)) {
        id = nextFallbackId++;
      }
      seenIds.add(id);
      if (id >= nextFallbackId) nextFallbackId = id + 1;

      result.add(
        Habit(
          id: id,
          title: _asString(item['title']),
          subtitle: _asString(item['subtitle']),
          iconCodePoint: _asInt(item['iconCodePoint']),
          iconFontFamily: _asString(item['iconFontFamily'], fallback: 'MaterialIcons'),
          colorHex: _asInt(item['colorHex'], fallback: 0xFF58CC02),
          bgColorHex: _asInt(item['bgColorHex'], fallback: 0xFF58A700),
          isCurrentFocus: _asBool(item['isCurrentFocus']),
          createdAt: _asString(item['createdAt']),
          timeOfDay: _asString(item['timeOfDay'], fallback: 'Anytime'),
          goalType: _asString(item['goalType'], fallback: 'off'),
          goalValue: _asInt(item['goalValue']).clamp(0, 1000000),
          scheduleDaysMask: _asInt(
            item['scheduleDaysMask'],
            fallback: Habit.allDaysMask,
          ),
          isArchived: _asBool(item['isArchived']),
        ),
      );
    }
    return result;
  }

  List<HabitLog> _parseLogs(List<dynamic> rawList, Set<int> validHabitIds) {
    final seenIds = <int>{};
    var nextFallbackId = 1;
    final result = <HabitLog>[];

    for (final item in rawList) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Each habitLog entry must be an object.');
      }
      final habitId = _asInt(item['habitId']);
      if (!validHabitIds.contains(habitId)) continue;

      var id = _asInt(item['id'], fallback: nextFallbackId);
      while (id <= 0 || seenIds.contains(id)) {
        id = nextFallbackId++;
      }
      seenIds.add(id);
      if (id >= nextFallbackId) nextFallbackId = id + 1;

      result.add(
        HabitLog(
          id: id,
          habitId: habitId,
          date: _asString(item['date']),
          isCompleted: _asBool(item['isCompleted']),
          progress: _asInt(item['progress']).clamp(0, 1000000),
        ),
      );
    }
    return result;
  }

  List<DiaryEntry> _parseDiaryEntries(List<dynamic> rawList) {
    final seenIds = <int>{};
    var nextFallbackId = 1;
    final result = <DiaryEntry>[];

    for (final item in rawList) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Each diary entry must be an object.');
      }
      var id = _asInt(item['id'], fallback: nextFallbackId);
      while (id <= 0 || seenIds.contains(id)) {
        id = nextFallbackId++;
      }
      seenIds.add(id);
      if (id >= nextFallbackId) nextFallbackId = id + 1;

      result.add(
        DiaryEntry(
          id: id,
          date: _asString(item['date']),
          dateLabel: _asString(item['dateLabel']),
          emoji: _asString(item['emoji']),
          emojiColorHex: _asInt(item['emojiColorHex']),
          moodLevel: _asInt(item['moodLevel'], fallback: 3).clamp(1, 5),
          title: _asString(item['title']),
          body: _asString(item['body']),
        ),
      );
    }
    return result;
  }

  Map<String, Object?> _habitToJson(Habit h) => <String, Object?>{
        'id': h.id,
        'title': h.title,
        'subtitle': h.subtitle,
        'iconCodePoint': h.iconCodePoint,
        'iconFontFamily': h.iconFontFamily,
        'colorHex': h.colorHex,
        'bgColorHex': h.bgColorHex,
        'isCurrentFocus': h.isCurrentFocus,
        'createdAt': h.createdAt,
        'timeOfDay': h.timeOfDay,
        'goalType': h.goalType,
        'goalValue': h.goalValue,
        'scheduleDaysMask': h.scheduleDaysMask,
        'isArchived': h.isArchived,
      };

  Map<String, Object?> _logToJson(HabitLog l) => <String, Object?>{
        'id': l.id,
        'habitId': l.habitId,
        'date': l.date,
        'isCompleted': l.isCompleted,
        'progress': l.progress,
      };

  Map<String, Object?> _diaryToJson(DiaryEntry d) => <String, Object?>{
        'id': d.id,
        'date': d.date,
        'dateLabel': d.dateLabel,
        'emoji': d.emoji,
        'emojiColorHex': d.emojiColorHex,
        'moodLevel': d.moodLevel,
        'title': d.title,
        'body': d.body,
      };

  String _asString(Object? value, {String fallback = ''}) =>
      value is String ? value : fallback;

  int _asInt(Object? value, {int fallback = 0}) =>
      value is int ? value : fallback;

  bool _asBool(Object? value, {bool fallback = false}) =>
      value is bool ? value : fallback;
}
