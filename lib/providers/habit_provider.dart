import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../domain/habit_analytics.dart';
import '../domain/repositories.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../services/database_helper.dart';

class HabitProvider with ChangeNotifier {
  HabitProvider({
    HabitRepository? repository,
    bool autoInit = true,
  }) : _repository = repository ?? DatabaseHelper.instance {
    if (autoInit) {
      unawaited(init());
    }
  }

  final HabitRepository _repository;

  List<Habit> _habits = [];
  List<HabitLog> _logsForSelectedDate = [];
  List<HabitLog> _allCompletedLogs = [];

  DateTime _selectedDate = DateTime.now();

  List<Habit> get habits => UnmodifiableListView(_habits);
  List<Habit> get activeHabits =>
      UnmodifiableListView(_habits.where((h) => !h.isArchived));
  List<Habit> get archivedHabits =>
      UnmodifiableListView(_habits.where((h) => h.isArchived));
  DateTime get selectedDate => _selectedDate;
  List<HabitLog> get allCompletedLogs => UnmodifiableListView(_allCompletedLogs);

  bool _isLoading = true;
  bool get isLoading => _isLoading;
  bool _isChangingDate = false;

  Future<void> init() async {
    try {
      await _loadHabits();
      await _loadLogsForSelectedDate();
      await _loadAllCompletedLogs();
    } catch (e) {
      debugPrint('HabitProvider init error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─────────────────────────── DATES & SCHEDULE FILTER ───────────────────────────

  Future<void> setSelectedDate(DateTime date) async {
    if (_isChangingDate) return;
    _isChangingDate = true;
    try {
      _selectedDate = date;
      await _loadLogsForSelectedDate();
      notifyListeners();
    } finally {
      _isChangingDate = false;
    }
  }

  String get selectedDateStr => DateFormat('yyyy-MM-dd').format(_selectedDate);

  /// Active habits scheduled to appear on [date].
  List<Habit> habitsForDate(DateTime date) {
    final formatted = DateFormat('MMM d, yyyy').format(date);
    final norm = DateTime(date.year, date.month, date.day);

    return _habits.where((h) {
      if (h.isArchived) return false;
      if (h.goalType == 'one_time') {
        return h.timeOfDay == formatted;
      }
      if (!h.isScheduledForWeekday(date.weekday)) {
        return false;
      }
      if (h.createdAt.isNotEmpty) {
        final created = DateTime.tryParse(h.createdAt);
        if (created != null) {
          final createdNorm = DateTime(created.year, created.month, created.day);
          if (norm.isBefore(createdNorm)) return false;
        }
      }
      return true;
    }).toList();
  }

  /// Daily progress summary for the currently selected date.
  ({int completed, int total, double ratio}) get selectedDateProgress {
    final scheduled = habitsForDate(_selectedDate);
    if (scheduled.isEmpty) {
      return (completed: 0, total: 0, ratio: 0.0);
    }
    final completed = scheduled
        .where((h) => isHabitCompletedOnSelectedDate(h.id))
        .length;
    return (
      completed: completed,
      total: scheduled.length,
      ratio: (completed / scheduled.length).clamp(0.0, 1.0),
    );
  }

  // ─────────────────────────── HABITS CRUD ───────────────────────────

  Future<void> _loadHabits() async {
    _habits = await _repository.readAllHabits();
  }

  Future<void> _clearOtherFocusFlags(int? keepHabitId) async {
    for (final existing in _habits) {
      if (existing.isCurrentFocus && existing.id != keepHabitId) {
        existing.isCurrentFocus = false;
        await _repository.updateHabit(existing);
      }
    }
  }

  Future<void> addHabit(Habit habit) async {
    if (habit.isCurrentFocus) {
      await _clearOtherFocusFlags(null);
    }
    await _repository.createHabit(habit);
    await _loadHabits();
    notifyListeners();
  }

  Future<void> updateHabit(Habit habit) async {
    if (habit.isCurrentFocus) {
      await _clearOtherFocusFlags(habit.id);
    }
    await _repository.updateHabit(habit);
    await _loadHabits();
    notifyListeners();
  }

  Future<void> toggleArchiveHabit(Habit habit) async {
    final updated = habit.copyWith(
      isArchived: !habit.isArchived,
      isCurrentFocus: habit.isArchived ? habit.isCurrentFocus : false,
    );
    await _repository.updateHabit(updated);
    await _loadHabits();
    notifyListeners();
  }

  Future<void> deleteHabit(int id) async {
    await _repository.deleteHabit(id);
    await _loadHabits();
    await _loadLogsForSelectedDate();
    await _loadAllCompletedLogs();
    notifyListeners();
  }

  Future<void> deleteAllHabits() async {
    await _repository.deleteAllHabits();
    await _loadHabits();
    await _loadLogsForSelectedDate();
    await _loadAllCompletedLogs();
    notifyListeners();
  }

  // ─────────────────────────── HABIT LOGS ───────────────────────────

  Future<void> _loadLogsForSelectedDate() async {
    _logsForSelectedDate = await _repository.getLogsForDate(selectedDateStr);
  }

  Future<void> _loadAllCompletedLogs() async {
    _allCompletedLogs = await _repository.getAllCompletedLogs();
  }

  bool isHabitCompletedOnSelectedDate(int habitId) {
    final log = _logsForSelectedDate
        .where((l) => l.habitId == habitId)
        .firstOrNull;
    if (log != null) return log.isCompleted;
    final habit = _habits.where((h) => h.id == habitId).firstOrNull;
    return habit?.goalType == 'negative';
  }

  int getHabitProgressOnSelectedDate(int habitId) {
    final log = _logsForSelectedDate
        .where((l) => l.habitId == habitId)
        .firstOrNull;
    return log?.progress ?? 0;
  }

  Future<void> updateHabitProgress(
    int habitId,
    int progress,
    bool isCompleted,
  ) async {
    await _repository.logHabitProgress(
      habitId,
      selectedDateStr,
      progress,
      isCompleted,
    );
    await _loadLogsForSelectedDate();
    await _loadAllCompletedLogs();
    notifyListeners();
  }

  Future<void> toggleHabitCompletion(int habitId) async {
    final currentlyCompleted = isHabitCompletedOnSelectedDate(habitId);
    final newState = !currentlyCompleted;

    await _repository.logHabitCompletion(habitId, selectedDateStr, newState);
    await _loadLogsForSelectedDate();
    await _loadAllCompletedLogs();
    notifyListeners();
  }

  // ─────────────────────────── DYNAMIC STATS ───────────────────────────

  int get currentStreak {
    if (_allCompletedLogs.isEmpty) return 0;

    final completedDates = <String>{};
    for (final log in _allCompletedLogs) {
      completedDates.add(log.date);
    }

    if (completedDates.isEmpty) return 0;

    final now = DateTime.now();
    final today = DateFormat('yyyy-MM-dd').format(now);
    final yesterday = DateFormat('yyyy-MM-dd').format(
      now.subtract(const Duration(days: 1)),
    );

    DateTime checkDate;
    if (completedDates.contains(today)) {
      checkDate = now;
    } else if (completedDates.contains(yesterday)) {
      checkDate = now.subtract(const Duration(days: 1));
    } else {
      return 0;
    }

    int streak = 0;
    while (true) {
      final dateStr = DateFormat('yyyy-MM-dd').format(checkDate);
      if (completedDates.contains(dateStr)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return streak;
  }

  int get longestStreak => HabitAnalytics.longestStreak(_allCompletedLogs);

  int getHabitStreak(int habitId) =>
      HabitAnalytics.habitStreak(habitId, _allCompletedLogs);

  bool get isStreakActiveToday {
    if (_allCompletedLogs.isEmpty) return false;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return _allCompletedLogs.any((log) => log.date == today);
  }

  double get completionRate {
    if (_allCompletedLogs.isEmpty || _habits.isEmpty) return 0.0;

    DateTime? earliestDate;
    for (final habit in _habits) {
      if (habit.createdAt.isEmpty) continue;
      final parsed = DateTime.tryParse(habit.createdAt);
      if (parsed == null) continue;
      if (earliestDate == null || parsed.isBefore(earliestDate)) {
        earliestDate = parsed;
      }
    }

    if (earliestDate == null) return 0.0;

    final today = DateTime.now();
    final totalDays = today.difference(earliestDate).inDays + 1;
    if (totalDays <= 0) return 0.0;

    final totalPossible = _habits.length * totalDays;
    final totalCompleted = _allCompletedLogs.length;

    return (totalCompleted / totalPossible).clamp(0.0, 1.0);
  }

  int get totalHabitsFinished => _allCompletedLogs.length;

  int get completedMorningHabitsCount {
    final morningIds = _habits
        .where((h) => h.timeOfDay.toLowerCase() == 'morning')
        .map((h) => h.id)
        .toSet();
    if (morningIds.isEmpty) return 0;
    return _allCompletedLogs.where((log) => morningIds.contains(log.habitId)).length;
  }

  Set<int> getCompletedDaysInMonth(int year, int month) {
    final completedDays = <int>{};
    for (final log in _allCompletedLogs) {
      final dateObj = DateTime.tryParse(log.date);
      if (dateObj != null && dateObj.year == year && dateObj.month == month) {
        completedDays.add(dateObj.day);
      }
    }
    return completedDays;
  }

  Future<void> refreshAll() async {
    await _loadHabits();
    await _loadLogsForSelectedDate();
    await _loadAllCompletedLogs();
    notifyListeners();
  }
}
