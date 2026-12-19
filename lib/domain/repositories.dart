import '../models/diary_entry.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';

/// Port for local habit and completion-log persistence.
abstract interface class HabitRepository {
  Future<List<Habit>> readAllHabits();
  Future<Habit> createHabit(Habit habit);
  Future<void> updateHabit(Habit habit);
  Future<void> deleteHabit(int id);
  Future<void> deleteAllHabits();

  Future<List<HabitLog>> getAllCompletedLogs();
  Future<List<HabitLog>> getAllLogs();
  Future<List<HabitLog>> getLogsForDate(String date);
  Future<void> logHabitCompletion(int habitId, String date, bool isCompleted);
  Future<void> logHabitProgress(
    int habitId,
    String date,
    int progress,
    bool isCompleted,
  );
}

/// Port for local diary entry persistence.
abstract interface class DiaryRepository {
  Future<List<DiaryEntry>> readAllDiaryEntries();
  Future<DiaryEntry> createDiaryEntry(DiaryEntry entry);
  Future<void> updateDiaryEntry(DiaryEntry entry);
  Future<void> deleteDiaryEntry(int id);
  Future<void> deleteAllDiaryEntries();
}

/// Port for atomic full-dataset replacement (used by offline JSON restore).
abstract interface class BackupDataStore {
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<DiaryEntry> diaryEntries,
  });
}
