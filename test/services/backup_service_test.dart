import 'dart:convert';

import 'package:dailybit/models/diary_entry.dart';
import 'package:dailybit/models/habit.dart';
import 'package:dailybit/services/backup_service.dart';
import 'package:dailybit/services/profile_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/in_memory_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryDatabase db;
  late ProfileStore profileStore;
  late BackupService backupService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = InMemoryDatabase();
    profileStore = ProfileStore();
    await profileStore.init('');
    backupService = BackupService(
      habitRepository: db,
      diaryRepository: db,
      dataStore: db,
      profileStore: profileStore,
    );
  });

  test('defaults display name to Guest and round-trips backup JSON cleanly', () async {
    expect(profileStore.displayName, equals('Guest'));

    await profileStore.saveDisplayName('Masykur');
    final habit = await db.createHabit(
      Habit(
        id: 0,
        title: 'Drink Water',
        subtitle: 'Daily',
        timeOfDay: 'Morning',
        goalType: 'repeat',
        goalValue: 8,
        createdAt: '2026-12-01',
      ),
    );
    await db.logHabitProgress(habit.id, '2026-12-20', 8, true);
    await db.createDiaryEntry(
      DiaryEntry(
        id: 0,
        date: '2026-12-20',
        dateLabel: 'Sunday, Dec 20',
        emoji: 'assets/icons/mood_5.svg',
        moodLevel: 5,
        title: 'Great day',
        body: 'Finished offline refactor!',
      ),
    );

    final exportedJson = await backupService.exportToJsonString();

    // Wipe everything locally
    await db.deleteAllHabits();
    await db.deleteAllDiaryEntries();
    await profileStore.saveDisplayName('Guest');
    expect(db.rawHabits, isEmpty);
    expect(db.rawLogs, isEmpty);
    expect(db.rawDiary, isEmpty);

    // Restore from JSON
    final summary = await backupService.importFromJsonString(exportedJson);
    expect(summary.habitsCount, equals(1));
    expect(summary.logsCount, equals(1));
    expect(summary.diaryEntriesCount, equals(1));
    expect(profileStore.displayName, equals('Masykur'));
    expect(db.rawHabits.single.title, equals('Drink Water'));
    expect(db.rawLogs.single.habitId, equals(db.rawHabits.single.id));
    expect(db.rawLogs.single.progress, equals(8));
    expect(db.rawDiary.single.title, equals('Great day'));
  });

  test('rejects invalid JSON and unsupported version without wiping existing data', () async {
    await db.createHabit(Habit(id: 0, title: 'Keep Me'));

    await expectLater(
      backupService.importFromJsonString('{not json'),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      backupService.importFromJsonString(
        jsonEncode({'version': 99, 'habits': <Object>[], 'habitLogs': <Object>[], 'diaryEntries': <Object>[]}),
      ),
      throwsA(isA<FormatException>()),
    );

    expect(db.rawHabits.single.title, equals('Keep Me'));
  });

  test('rejects backups larger than 10 MB', () async {
    final huge = 'a' * (BackupService.maxBackupBytes + 1);
    await expectLater(
      backupService.importFromJsonString(huge),
      throwsA(isA<FormatException>()),
    );
  });

  test('clamps moodLevel to 1..5 and drops orphaned logs on import', () async {
    final payload = jsonEncode({
      'version': 1,
      'habits': [
        {'id': 10, 'title': 'Meditate', 'goalValue': 10},
      ],
      'habitLogs': [
        {'id': 1, 'habitId': 10, 'date': '2026-12-20', 'isCompleted': true, 'progress': 10},
        {'id': 2, 'habitId': 999, 'date': '2026-12-20', 'isCompleted': true, 'progress': 1},
      ],
      'diaryEntries': [
        {'id': 1, 'date': '2026-12-20', 'moodLevel': 99, 'title': 'High mood'},
      ],
    });

    final summary = await backupService.importFromJsonString(payload);
    expect(summary.habitsCount, equals(1));
    expect(summary.logsCount, equals(1));
    expect(summary.diaryEntriesCount, equals(1));
    expect(db.rawDiary.single.moodLevel, equals(5));
  });
}
