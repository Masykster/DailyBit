import 'package:dailybit/domain/repositories.dart';
import 'package:dailybit/models/diary_entry.dart';
import 'package:dailybit/models/habit.dart';
import 'package:dailybit/models/habit_log.dart';

class InMemoryDatabase
    implements HabitRepository, DiaryRepository, BackupDataStore {
  final List<Habit> _habits = [];
  final List<HabitLog> _logs = [];
  final List<DiaryEntry> _diary = [];

  int _nextHabitId = 1;
  int _nextLogId = 1;
  int _nextDiaryId = 1;

  List<Habit> get rawHabits => List<Habit>.unmodifiable(_habits);
  List<HabitLog> get rawLogs => List<HabitLog>.unmodifiable(_logs);
  List<DiaryEntry> get rawDiary => List<DiaryEntry>.unmodifiable(_diary);

  @override
  Future<List<Habit>> readAllHabits() async => List<Habit>.from(_habits);

  @override
  Future<Habit> createHabit(Habit habit) async {
    final id = _nextHabitId++;
    final copy = Habit(
      id: id,
      title: habit.title,
      subtitle: habit.subtitle,
      iconCodePoint: habit.iconCodePoint,
      iconFontFamily: habit.iconFontFamily,
      colorHex: habit.colorHex,
      bgColorHex: habit.bgColorHex,
      isCurrentFocus: habit.isCurrentFocus,
      createdAt: habit.createdAt,
      timeOfDay: habit.timeOfDay,
      goalType: habit.goalType,
      goalValue: habit.goalValue,
      scheduleDaysMask: habit.scheduleDaysMask,
      isArchived: habit.isArchived,
    );
    _habits.add(copy);
    return copy;
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    final idx = _habits.indexWhere((h) => h.id == habit.id);
    if (idx >= 0) {
      _habits[idx] = habit;
    } else {
      _habits.add(habit);
    }
  }

  @override
  Future<void> deleteHabit(int id) async {
    _habits.removeWhere((h) => h.id == id);
    _logs.removeWhere((l) => l.habitId == id);
  }

  @override
  Future<void> deleteAllHabits() async {
    _habits.clear();
    _logs.clear();
  }

  @override
  Future<List<HabitLog>> getAllCompletedLogs() async =>
      _logs.where((l) => l.isCompleted).toList();

  @override
  Future<List<HabitLog>> getAllLogs() async => List<HabitLog>.from(_logs);

  @override
  Future<List<HabitLog>> getLogsForDate(String date) async =>
      _logs.where((l) => l.date == date).toList();

  @override
  Future<void> logHabitCompletion(
    int habitId,
    String date,
    bool isCompleted,
  ) async {
    final idx = _logs.indexWhere((l) => l.habitId == habitId && l.date == date);
    if (idx >= 0) {
      final existing = _logs[idx];
      _logs[idx] = HabitLog(
        id: existing.id,
        habitId: habitId,
        date: date,
        isCompleted: isCompleted,
        progress: existing.progress,
      );
    } else {
      _logs.add(
        HabitLog(
          id: _nextLogId++,
          habitId: habitId,
          date: date,
          isCompleted: isCompleted,
        ),
      );
    }
  }

  @override
  Future<void> logHabitProgress(
    int habitId,
    String date,
    int progress,
    bool isCompleted,
  ) async {
    final idx = _logs.indexWhere((l) => l.habitId == habitId && l.date == date);
    if (idx >= 0) {
      _logs[idx] = HabitLog(
        id: _logs[idx].id,
        habitId: habitId,
        date: date,
        isCompleted: isCompleted,
        progress: progress,
      );
    } else {
      _logs.add(
        HabitLog(
          id: _nextLogId++,
          habitId: habitId,
          date: date,
          isCompleted: isCompleted,
          progress: progress,
        ),
      );
    }
  }

  @override
  Future<List<DiaryEntry>> readAllDiaryEntries() async {
    final entries = List<DiaryEntry>.from(_diary)
      ..sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  @override
  Future<DiaryEntry> createDiaryEntry(DiaryEntry entry) async {
    final copy = DiaryEntry(
      id: _nextDiaryId++,
      date: entry.date,
      dateLabel: entry.dateLabel,
      emoji: entry.emoji,
      emojiColorHex: entry.emojiColorHex,
      moodLevel: entry.moodLevel,
      title: entry.title,
      body: entry.body,
    );
    _diary.add(copy);
    return copy;
  }

  @override
  Future<void> updateDiaryEntry(DiaryEntry entry) async {
    final idx = _diary.indexWhere((d) => d.id == entry.id);
    if (idx >= 0) {
      _diary[idx] = entry;
    } else {
      _diary.add(entry);
    }
  }

  @override
  Future<void> deleteDiaryEntry(int id) async {
    _diary.removeWhere((d) => d.id == id);
  }

  @override
  Future<void> deleteAllDiaryEntries() async {
    _diary.clear();
  }

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitLog> logs,
    required List<DiaryEntry> diaryEntries,
  }) async {
    _habits
      ..clear()
      ..addAll(habits);
    _logs
      ..clear()
      ..addAll(logs);
    _diary
      ..clear()
      ..addAll(diaryEntries);

    _nextHabitId = habits.isEmpty
        ? 1
        : habits.map((h) => h.id).reduce((a, b) => a > b ? a : b) + 1;
    _nextLogId = logs.isEmpty
        ? 1
        : logs.map((l) => l.id).reduce((a, b) => a > b ? a : b) + 1;
    _nextDiaryId = diaryEntries.isEmpty
        ? 1
        : diaryEntries.map((d) => d.id).reduce((a, b) => a > b ? a : b) + 1;
  }
}
