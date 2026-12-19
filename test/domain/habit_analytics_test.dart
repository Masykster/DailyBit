import 'package:dailybit/domain/habit_analytics.dart';
import 'package:dailybit/models/diary_entry.dart';
import 'package:dailybit/models/habit.dart';
import 'package:dailybit/models/habit_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('longestStreak finds best consecutive run across multiple gaps', () {
    final logs = [
      HabitLog(id: 1, habitId: 1, date: '2026-12-01', isCompleted: true),
      HabitLog(id: 2, habitId: 1, date: '2026-12-02', isCompleted: true),
      HabitLog(id: 3, habitId: 1, date: '2026-12-05', isCompleted: true),
      HabitLog(id: 4, habitId: 1, date: '2026-12-06', isCompleted: true),
      HabitLog(id: 5, habitId: 1, date: '2026-12-07', isCompleted: true),
      HabitLog(id: 6, habitId: 1, date: '2026-12-08', isCompleted: true),
    ];
    expect(HabitAnalytics.longestStreak(logs), equals(4));
  });

  test('habitStreak isolates streaks per habit ID', () {
    final now = DateTime(2026, 12, 20);
    final logs = [
      HabitLog(id: 1, habitId: 1, date: '2026-12-20', isCompleted: true),
      HabitLog(id: 2, habitId: 1, date: '2026-12-19', isCompleted: true),
      HabitLog(id: 3, habitId: 2, date: '2026-12-20', isCompleted: true),
    ];
    expect(HabitAnalytics.habitStreak(1, logs, now: now), equals(2));
    expect(HabitAnalytics.habitStreak(2, logs, now: now), equals(1));
    expect(HabitAnalytics.habitStreak(99, logs, now: now), equals(0));
  });

  test('buildHeatmap returns exact weeks * 7 cells with scaled intensity', () {
    final now = DateTime(2026, 12, 20);
    final habits = [Habit(id: 1, title: 'A'), Habit(id: 2, title: 'B')];
    final logs = [
      HabitLog(id: 1, habitId: 1, date: '2026-12-20', isCompleted: true),
      HabitLog(id: 2, habitId: 2, date: '2026-12-20', isCompleted: true),
      HabitLog(id: 3, habitId: 1, date: '2026-12-19', isCompleted: true),
    ];
    final cells = HabitAnalytics.buildHeatmap(
      habits: habits,
      completedLogs: logs,
      weeks: 12,
      now: now,
    );
    expect(cells, hasLength(84));
    expect(cells.last.completedCount, equals(2));
    expect(cells.last.intensity, equals(4));
    expect(cells[cells.length - 2].intensity, equals(2));
  });

  test('moodHabitCorrelation compares high-habit vs low-habit days accurately', () {
    final habits = [Habit(id: 1, title: 'A'), Habit(id: 2, title: 'B')];
    final logs = [
      HabitLog(id: 1, habitId: 1, date: '2026-12-19', isCompleted: true),
      HabitLog(id: 2, habitId: 2, date: '2026-12-19', isCompleted: true),
    ];
    final diary = [
      DiaryEntry(id: 1, date: '2026-12-19', moodLevel: 5),
      DiaryEntry(id: 2, date: '2026-12-20', moodLevel: 2),
    ];

    final insight = HabitAnalytics.moodHabitCorrelation(
      habits: habits,
      completedLogs: logs,
      diaryEntries: diary,
    );
    expect(insight.hasEnoughData, isTrue);
    expect(insight.highHabitAvgMood, equals(5.0));
    expect(insight.lowHabitAvgMood, equals(2.0));
  });

  test('computeXp and computeAchievements calculate deterministic level and 8 badges', () {
    final xp = HabitAnalytics.computeXp(
      completedLogsCount: 10,
      diaryEntriesCount: 5,
      longestStreakDays: 4,
    );
    expect(xp.totalXp, equals(10 * 15 + 5 * 20 + 4 * 25)); // 350 XP
    expect(xp.level, greaterThanOrEqualTo(2));

    final achievements = HabitAnalytics.computeAchievements(
      habits: [Habit(id: 1, title: 'Morning Run', timeOfDay: 'Morning')],
      completedLogs: List.generate(
        5,
        (i) => HabitLog(id: i + 1, habitId: 1, date: '2026-12-0${i + 1}', isCompleted: true),
      ),
      diaryEntries: const [],
      currentStreak: 5,
      bestStreak: 7,
    );
    expect(achievements, hasLength(8));
    expect(achievements.firstWhere((a) => a.title == 'First Step').claimed, isTrue);
    expect(achievements.firstWhere((a) => a.title == 'Early Bird').claimed, isTrue);
    expect(achievements.firstWhere((a) => a.title == '7-Day Spark').claimed, isTrue);
    expect(achievements.firstWhere((a) => a.title == 'Wildfire').claimed, isFalse);
  });
}
