import 'package:intl/intl.dart';

import '../models/diary_entry.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';

class HeatmapCell {
  const HeatmapCell({
    required this.date,
    required this.completedCount,
    required this.intensity,
  });

  final DateTime date;
  final int completedCount;

  /// 0 = none, 1 = low, 2 = medium, 3 = high, 4 = full/peak
  final int intensity;
}

class WeeklyDayStat {
  const WeeklyDayStat({
    required this.date,
    required this.label,
    required this.completedCount,
  });

  final DateTime date;
  final String label;
  final int completedCount;
}

class MoodCorrelationInsight {
  const MoodCorrelationInsight({
    required this.highHabitAvgMood,
    required this.lowHabitAvgMood,
    required this.pairedDaysCount,
  });

  final double? highHabitAvgMood;
  final double? lowHabitAvgMood;
  final int pairedDaysCount;

  bool get hasEnoughData =>
      pairedDaysCount >= 2 && highHabitAvgMood != null && lowHabitAvgMood != null;
}

class MoodTrendPoint {
  const MoodTrendPoint({
    required this.date,
    required this.averageMood,
  });

  final DateTime date;
  final double? averageMood;
}

class XpSummary {
  const XpSummary({
    required this.totalXp,
    required this.level,
    required this.title,
    required this.currentLevelXp,
    required this.nextLevelXp,
  });

  final int totalXp;
  final int level;
  final String title;
  final int currentLevelXp;
  final int nextLevelXp;

  double get progress =>
      nextLevelXp > 0 ? (currentLevelXp / nextLevelXp).clamp(0.0, 1.0) : 0.0;
}

class AchievementProgress {
  const AchievementProgress({
    required this.title,
    required this.description,
    required this.emoji,
    required this.level,
    required this.claimed,
    required this.progress,
    required this.progressLabel,
  });

  final String title;
  final String description;
  final String emoji;
  final int level;
  final bool claimed;
  final double progress;
  final String progressLabel;
}

/// Pure, in-process analytics engine for streaks, heatmaps, mood correlation, XP & achievements.
class HabitAnalytics {
  HabitAnalytics._();

  static final DateFormat _isoFmt = DateFormat('yyyy-MM-dd');
  static final DateFormat _dayFmt = DateFormat('E');

  static int longestStreak(List<HabitLog> completedLogs) {
    final dates = <DateTime>[];
    final seen = <String>{};
    for (final log in completedLogs) {
      if (!log.isCompleted || !seen.add(log.date)) continue;
      final parsed = DateTime.tryParse(log.date);
      if (parsed != null) {
        dates.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
    }
    if (dates.isEmpty) return 0;
    dates.sort();

    var best = 1;
    var current = 1;
    for (var i = 1; i < dates.length; i++) {
      final diff = dates[i].difference(dates[i - 1]).inDays;
      if (diff == 1) {
        current++;
        if (current > best) best = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return best;
  }

  /// Current consecutive-day streak for a single habit.
  static int habitStreak(
    int habitId,
    List<HabitLog> completedLogs, {
    DateTime? now,
  }) {
    final dates = <String>{};
    for (final log in completedLogs) {
      if (log.habitId == habitId && log.isCompleted) {
        dates.add(log.date);
      }
    }
    if (dates.isEmpty) return 0;

    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final todayStr = _isoFmt.format(today);
    final yesterday = today.subtract(const Duration(days: 1));
    final yesterdayStr = _isoFmt.format(yesterday);

    DateTime cursor;
    if (dates.contains(todayStr)) {
      cursor = today;
    } else if (dates.contains(yesterdayStr)) {
      cursor = yesterday;
    } else {
      return 0;
    }

    var streak = 0;
    while (dates.contains(_isoFmt.format(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Builds a GitHub-style [weeks] × 7 heatmap ending on the current week.
  static List<HeatmapCell> buildHeatmap({
    required List<Habit> habits,
    required List<HabitLog> completedLogs,
    int weeks = 12,
    DateTime? now,
  }) {
    final countsByDate = <String, int>{};
    for (final log in completedLogs) {
      if (!log.isCompleted) continue;
      countsByDate[log.date] = (countsByDate[log.date] ?? 0) + 1;
    }

    final activeCount = habits.where((h) => !h.isArchived).length;
    final denominator = activeCount > 0 ? activeCount : 1;

    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final totalDays = weeks * 7;
    final start = today.subtract(Duration(days: totalDays - 1));

    return List<HeatmapCell>.generate(totalDays, (i) {
      final day = start.add(Duration(days: i));
      final count = countsByDate[_isoFmt.format(day)] ?? 0;
      int intensity = 0;
      if (count > 0) {
        final ratio = count / denominator;
        if (ratio >= 0.95) {
          intensity = 4;
        } else if (ratio >= 0.65) {
          intensity = 3;
        } else if (ratio >= 0.35) {
          intensity = 2;
        } else {
          intensity = 1;
        }
      }
      return HeatmapCell(date: day, completedCount: count, intensity: intensity);
    });
  }

  /// Last 7 days daily completion totals for bar chart.
  static List<WeeklyDayStat> weeklyCompletions(
    List<HabitLog> completedLogs, {
    DateTime? now,
  }) {
    final countsByDate = <String, int>{};
    for (final log in completedLogs) {
      if (!log.isCompleted) continue;
      countsByDate[log.date] = (countsByDate[log.date] ?? 0) + 1;
    }

    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    return List<WeeklyDayStat>.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      return WeeklyDayStat(
        date: day,
        label: _dayFmt.format(day).substring(0, 1).toUpperCase(),
        completedCount: countsByDate[_isoFmt.format(day)] ?? 0,
      );
    });
  }

  /// Compares average mood on high-habit days (>=50% active habits) vs low-habit days.
  static MoodCorrelationInsight moodHabitCorrelation({
    required List<Habit> habits,
    required List<HabitLog> completedLogs,
    required List<DiaryEntry> diaryEntries,
  }) {
    if (diaryEntries.isEmpty) {
      return const MoodCorrelationInsight(
        highHabitAvgMood: null,
        lowHabitAvgMood: null,
        pairedDaysCount: 0,
      );
    }

    final completionsByDate = <String, int>{};
    for (final log in completedLogs) {
      if (!log.isCompleted) continue;
      completionsByDate[log.date] = (completionsByDate[log.date] ?? 0) + 1;
    }

    final moodsByDate = <String, List<int>>{};
    for (final entry in diaryEntries) {
      if (entry.date.isEmpty) continue;
      moodsByDate.putIfAbsent(entry.date, () => []).add(entry.moodLevel.clamp(1, 5));
    }

    final activeHabits = habits.where((h) => !h.isArchived).length;
    final threshold = activeHabits > 1 ? (activeHabits / 2).ceil() : 1;

    final highMoods = <double>[];
    final lowMoods = <double>[];

    for (final entry in moodsByDate.entries) {
      final avgMood = entry.value.reduce((a, b) => a + b) / entry.value.length;
      final completed = completionsByDate[entry.key] ?? 0;
      if (completed >= threshold) {
        highMoods.add(avgMood);
      } else {
        lowMoods.add(avgMood);
      }
    }

    final double? highAvg = highMoods.isEmpty
        ? null
        : highMoods.reduce((a, b) => a + b) / highMoods.length;
    final double? lowAvg = lowMoods.isEmpty
        ? null
        : lowMoods.reduce((a, b) => a + b) / lowMoods.length;

    return MoodCorrelationInsight(
      highHabitAvgMood: highAvg,
      lowHabitAvgMood: lowAvg,
      pairedDaysCount: moodsByDate.length,
    );
  }

  /// Last [days] daily average mood values for sparkline chart.
  static List<MoodTrendPoint> moodSparkline(
    List<DiaryEntry> diaryEntries, {
    int days = 14,
    DateTime? now,
  }) {
    final moodsByDate = <String, List<int>>{};
    for (final entry in diaryEntries) {
      if (entry.date.isEmpty) continue;
      moodsByDate.putIfAbsent(entry.date, () => []).add(entry.moodLevel.clamp(1, 5));
    }

    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    return List<MoodTrendPoint>.generate(days, (i) {
      final day = today.subtract(Duration(days: days - 1 - i));
      final list = moodsByDate[_isoFmt.format(day)];
      final avg = (list == null || list.isEmpty)
          ? null
          : list.reduce((a, b) => a + b) / list.length;
      return MoodTrendPoint(date: day, averageMood: avg);
    });
  }

  /// Deterministic XP & Level computed from local activity (zero extra DB schema).
  static XpSummary computeXp({
    required int completedLogsCount,
    required int diaryEntriesCount,
    required int longestStreakDays,
  }) {
    final totalXp =
        (completedLogsCount * 15) + (diaryEntriesCount * 20) + (longestStreakDays * 25);

    var level = 1;
    var remaining = totalXp;
    var needed = 100;
    while (remaining >= needed) {
      remaining -= needed;
      level++;
      needed = 100 + (level - 1) * 50;
    }

    final String title;
    if (level >= 15) {
      title = 'Habit Legend';
    } else if (level >= 10) {
      title = 'Master Builder';
    } else if (level >= 6) {
      title = 'Consistency Pro';
    } else if (level >= 3) {
      title = 'Rising Sprout';
    } else {
      title = 'Seedling';
    }

    return XpSummary(
      totalXp: totalXp,
      level: level,
      title: title,
      currentLevelXp: remaining,
      nextLevelXp: needed,
    );
  }

  /// Expanded 8 dynamic achievements combining Habits, Streaks, and Diary.
  static List<AchievementProgress> computeAchievements({
    required List<Habit> habits,
    required List<HabitLog> completedLogs,
    required List<DiaryEntry> diaryEntries,
    required int currentStreak,
    required int bestStreak,
  }) {
    final finished = completedLogs.length;
    final habitsCount = habits.length;
    final diaryCount = diaryEntries.length;

    final morningIds = habits
        .where((h) => h.timeOfDay.toLowerCase() == 'morning')
        .map((h) => h.id)
        .toSet();
    final morningFinished =
        completedLogs.where((l) => morningIds.contains(l.habitId)).length;

    final streakValue = bestStreak > currentStreak ? bestStreak : currentStreak;

    return [
      AchievementProgress(
        title: 'First Step',
        description: 'Complete your first habit',
        emoji: '🌱',
        level: 1,
        claimed: finished >= 1,
        progress: (finished / 1).clamp(0.0, 1.0),
        progressLabel: '${finished.clamp(0, 1)} / 1',
      ),
      AchievementProgress(
        title: '7-Day Spark',
        description: 'Reach a 7 day streak',
        emoji: '⚡',
        level: 2,
        claimed: streakValue >= 7,
        progress: (streakValue / 7).clamp(0.0, 1.0),
        progressLabel: '$streakValue / 7',
      ),
      AchievementProgress(
        title: 'Early Bird',
        description: 'Complete 5 morning habits',
        emoji: '🌅',
        level: 2,
        claimed: morningFinished >= 5,
        progress: (morningFinished / 5).clamp(0.0, 1.0),
        progressLabel: '$morningFinished / 5',
      ),
      AchievementProgress(
        title: 'Scholar',
        description: 'Finish 25 total habits',
        emoji: '📚',
        level: 3,
        claimed: finished >= 25,
        progress: (finished / 25).clamp(0.0, 1.0),
        progressLabel: '$finished / 25',
      ),
      AchievementProgress(
        title: 'Journal Keeper',
        description: 'Write 10 diary entries',
        emoji: '📔',
        level: 3,
        claimed: diaryCount >= 10,
        progress: (diaryCount / 10).clamp(0.0, 1.0),
        progressLabel: '$diaryCount / 10',
      ),
      AchievementProgress(
        title: 'Wildfire',
        description: 'Reach a 30 day streak',
        emoji: '🔥',
        level: 4,
        claimed: streakValue >= 30,
        progress: (streakValue / 30).clamp(0.0, 1.0),
        progressLabel: '$streakValue / 30',
      ),
      AchievementProgress(
        title: 'Centurion',
        description: 'Finish 100 total habits',
        emoji: '💎',
        level: 5,
        claimed: finished >= 100,
        progress: (finished / 100).clamp(0.0, 1.0),
        progressLabel: '$finished / 100',
      ),
      AchievementProgress(
        title: 'Habit Architect',
        description: 'Create 15 distinct habits',
        emoji: '🏆',
        level: 5,
        claimed: habitsCount >= 15,
        progress: (habitsCount / 15).clamp(0.0, 1.0),
        progressLabel: '$habitsCount / 15',
      ),
    ];
  }
}
