import 'package:cupertino_calendar_picker/cupertino_calendar_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/habit_analytics.dart';
import '../../models/habit.dart';
import '../../providers/diary_provider.dart';
import '../../providers/habit_provider.dart';
import '../../utils/app_toast.dart';
import '../../widgets/chiclet_habit_card.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final habitProvider = context.watch<HabitProvider>();
    final diaryProvider = context.watch<DiaryProvider>();

    if (habitProvider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF58CC02)),
      );
    }

    final achievements = HabitAnalytics.computeAchievements(
      habits: habitProvider.habits,
      completedLogs: habitProvider.allCompletedLogs,
      diaryEntries: diaryProvider.diaryEntries,
      currentStreak: habitProvider.currentStreak,
      bestStreak: habitProvider.longestStreak,
    );

    return Column(
      children: [
        _buildTabBar(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _InsightsCalendarTab(
                habitProvider: habitProvider,
                diaryProvider: diaryProvider,
              ),
              _AllHabitsTab(provider: habitProvider),
              _AchievementsTab(achievements: achievements),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFF58A700),
        unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
        indicatorColor: const Color(0xFF58CC02),
        indicatorWeight: 3,
        labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 13),
        tabs: const [
          Tab(text: 'Insights'),
          Tab(text: 'All Habits'),
          Tab(text: 'Achievements'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  TAB 1: INSIGHTS + HEATMAP + CALENDAR
// ─────────────────────────────────────────────────────────

class _InsightsCalendarTab extends StatefulWidget {
  const _InsightsCalendarTab({
    required this.habitProvider,
    required this.diaryProvider,
  });

  final HabitProvider habitProvider;
  final DiaryProvider diaryProvider;

  @override
  State<_InsightsCalendarTab> createState() => _InsightsCalendarTabState();
}

class _InsightsCalendarTabState extends State<_InsightsCalendarTab> {
  DateTime? _selectedPickerDate;

  List<Habit> _habitsCompletedOn(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return widget.habitProvider.habits.where((h) {
      return widget.habitProvider.allCompletedLogs.any(
        (log) => log.habitId == h.id && log.date == dateStr && log.isCompleted,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final hp = widget.habitProvider;
    final dp = widget.diaryProvider;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    final heatmap = HabitAnalytics.buildHeatmap(
      habits: hp.habits,
      completedLogs: hp.allCompletedLogs,
      weeks: 12,
      now: now,
    );
    final weekly = HabitAnalytics.weeklyCompletions(hp.allCompletedLogs, now: now);
    final correlation = HabitAnalytics.moodHabitCorrelation(
      habits: hp.habits,
      completedLogs: hp.allCompletedLogs,
      diaryEntries: dp.diaryEntries,
    );
    final pickedHabits = _selectedPickerDate != null
        ? _habitsCompletedOn(_selectedPickerDate!)
        : <Habit>[];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // ─── STATS ROW (Current Streak / Best Streak / Finished) ───
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MiniStatCard(
                    label: 'STREAK',
                    value: '${hp.currentStreak}d',
                    icon: Icons.local_fire_department_rounded,
                    color: const Color(0xFFE23409),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStatCard(
                    label: 'BEST',
                    value: '${hp.longestStreak}d',
                    icon: Icons.emoji_events_rounded,
                    color: const Color(0xFFFFA000),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStatCard(
                    label: 'DONE',
                    value: '${hp.totalHabitsFinished}',
                    icon: Icons.check_circle_rounded,
                    color: const Color(0xFF58CC02),
                  ),
                ),
              ],
            ),
          ).animate().fade(duration: 300.ms).slideY(begin: 0.08),
          const SizedBox(height: 16),

          // ─── 12-WEEK CONSISTENCY HEATMAP ───
          _ConsistencyHeatmapCard(cells: heatmap),
          const SizedBox(height: 16),

          // ─── WEEKLY BARS + MOOD CORRELATION ───
          _WeeklyBarsCard(stats: weekly),
          const SizedBox(height: 16),
          _MoodCorrelationCard(insight: correlation),
          const SizedBox(height: 16),

          // ─── EMBEDDED CUPERTINO CALENDAR ───
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: CupertinoCalendar(
              minimumDateTime: DateTime(now.year - 2),
              maximumDateTime: now,
              initialDateTime: _selectedPickerDate ?? now,
              currentDateTime: now,
              mode: CupertinoCalendarMode.date,
              onDateTimeChanged: (date) => setState(() => _selectedPickerDate = date),
            ),
          ),
          const SizedBox(height: 16),

          if (_selectedPickerDate != null) ...[
            Text(
              pickedHabits.isEmpty
                  ? 'No habits completed on ${DateFormat('MMM d').format(_selectedPickerDate!)}'
                  : 'Completed on ${DateFormat('MMM d, yyyy').format(_selectedPickerDate!)}',
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            ...pickedHabits.map(
              (h) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ChicletHabitCard(habit: h, provider: hp, isFuture: true),
              ),
            ),
          ],
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: cs.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.fredoka(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConsistencyHeatmapCard extends StatelessWidget {
  const _ConsistencyHeatmapCard({required this.cells});

  final List<HeatmapCell> cells;

  Color _colorForIntensity(BuildContext context, int intensity) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (intensity) {
      case 1:
        return const Color(0xFF58CC02).withValues(alpha: 0.28);
      case 2:
        return const Color(0xFF58CC02).withValues(alpha: 0.52);
      case 3:
        return const Color(0xFF58CC02).withValues(alpha: 0.78);
      case 4:
        return const Color(0xFF58CC02);
      default:
        return isDark ? Colors.white10 : Colors.grey.shade200;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final weeks = (cells.length / 7).ceil();
    final dateFmt = DateFormat('MMM d');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '12-Week Consistency',
                style: GoogleFonts.fredoka(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              Row(
                children: [
                  Text('Less', style: GoogleFonts.nunito(fontSize: 10, color: cs.onSurfaceVariant)),
                  const SizedBox(width: 4),
                  for (var lvl = 0; lvl <= 4; lvl++)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: _colorForIntensity(context, lvl),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text('More', style: GoogleFonts.nunito(fontSize: 10, color: cs.onSurfaceVariant)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: List.generate(weeks, (w) {
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Column(
                    children: List.generate(7, (d) {
                      final idx = w * 7 + d;
                      if (idx >= cells.length) return const SizedBox(width: 18, height: 18);
                      final cell = cells[idx];
                      return Tooltip(
                        message: '${dateFmt.format(cell.date)}: ${cell.completedCount} completed',
                        child: Container(
                          width: 18,
                          height: 18,
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: _colorForIntensity(context, cell.intensity),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBarsCard extends StatelessWidget {
  const _WeeklyBarsCard({required this.stats});

  final List<WeeklyDayStat> stats;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxCount = stats.fold<int>(
      1,
      (max, item) => item.completedCount > max ? item.completedCount : max,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Last 7 Days',
            style: GoogleFonts.fredoka(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: stats.map((day) {
                final frac = day.completedCount / maxCount;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${day.completedCount}',
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 20,
                        height: (frac * 48).clamp(4.0, 48.0),
                        decoration: BoxDecoration(
                          color: day.completedCount > 0
                              ? const Color(0xFF58CC02)
                              : cs.outlineVariant.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        day.label,
                        style: GoogleFonts.fredoka(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodCorrelationCard extends StatelessWidget {
  const _MoodCorrelationCard({required this.insight});

  final MoodCorrelationInsight insight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_graph_rounded, color: Color(0xFF1CB0F6), size: 20),
              const SizedBox(width: 8),
              Text(
                'Habit × Mood Insight',
                style: GoogleFonts.fredoka(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!insight.hasEnoughData)
            Text(
              'Log habits and write at least 2 diary entries on different days to unlock your personal mood correlation.',
              style: GoogleFonts.nunito(fontSize: 13, color: cs.onSurfaceVariant, height: 1.4),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _CorrelationChip(
                    label: 'High-Habit Days',
                    score: insight.highHabitAvgMood!.toStringAsFixed(1),
                    accent: const Color(0xFF58CC02),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CorrelationChip(
                    label: 'Low-Habit Days',
                    score: insight.lowHabitAvgMood!.toStringAsFixed(1),
                    accent: const Color(0xFFFF9600),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CorrelationChip extends StatelessWidget {
  const _CorrelationChip({
    required this.label,
    required this.score,
    required this.accent,
  });

  final String label;
  final String score;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$score / 5.0',
            style: GoogleFonts.fredoka(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  TAB 2: ALL HABITS (+ ARCHIVED)
// ─────────────────────────────────────────────────────────

class _AllHabitsTab extends StatelessWidget {
  final HabitProvider provider;

  const _AllHabitsTab({required this.provider});

  static const _categories = ['ANYTIME', 'MORNING', 'AFTERNOON', 'EVENING'];

  @override
  Widget build(BuildContext context) {
    final activeHabits = provider.activeHabits;
    final archivedHabits = provider.archivedHabits;
    final cs = Theme.of(context).colorScheme;

    if (activeHabits.isEmpty && archivedHabits.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.checklist_rounded, size: 64, color: cs.outlineVariant),
            const SizedBox(height: 16),
            Text(
              'No habits yet',
              style: GoogleFonts.fredoka(fontSize: 18, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Text(
              'Add habits from the Today tab',
              style: GoogleFonts.nunito(fontSize: 13, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    final grouped = <String, List<Habit>>{
      for (final cat in _categories) cat: [],
    };
    for (final habit in activeHabits) {
      final raw = habit.timeOfDay.toUpperCase();
      final cat = _categories.contains(raw) ? raw : 'ANYTIME';
      grouped[cat]!.add(habit);
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          ...grouped.entries.expand((e) {
            if (e.value.isEmpty) return <Widget>[];
            return [
              Padding(
                padding: const EdgeInsets.only(bottom: 10, top: 4),
                child: Text(
                  e.key,
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurfaceVariant,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              ...e.value.map(
                (habit) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ChicletHabitCard(habit: habit, provider: provider, isFuture: true),
                ),
              ),
            ];
          }),
          if (archivedHabits.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'ARCHIVED (${archivedHabits.length})',
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.orange.shade700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            ...archivedHabits.map(
              (habit) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: ListTile(
                  title: Text(
                    habit.title,
                    style: GoogleFonts.fredoka(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    habit.subtitle,
                    style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      provider.toggleArchiveHabit(habit);
                      AppToast.success(context, '"${habit.title}" dipulihkan!');
                    },
                    child: Text(
                      'RESTORE',
                      style: GoogleFonts.fredoka(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF58CC02),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  TAB 3: ACHIEVEMENTS (8 DYNAMIC BADGES)
// ─────────────────────────────────────────────────────────

class _AchievementsTab extends StatelessWidget {
  final List<AchievementProgress> achievements;

  const _AchievementsTab({required this.achievements});

  @override
  Widget build(BuildContext context) {
    final total = achievements.length;
    final done = achievements.where((a) => a.claimed).length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          _AchievementHeroCard(done: done, total: total),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: achievements.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.74,
            ),
            itemBuilder: (context, i) => _AchievementCard(a: achievements[i]),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _AchievementHeroCard extends StatelessWidget {
  final int done;
  final int total;
  const _AchievementHeroCard({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = total > 0 ? done / total : 0.0;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF58CC02).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF58CC02).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Achievements',
                  style: GoogleFonts.fredoka(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'TOTAL PROGRESS',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurfaceVariant,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  '$done / $total',
                  style: GoogleFonts.fredoka(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF58A700),
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: cs.outlineVariant,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF58CC02)),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  pct >= 0.5
                      ? "You're halfway to becoming a Master Habit Builder!"
                      : 'Keep going — every habit counts!',
                  style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFF58CC02),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.star_rounded, color: Colors.white, size: 32),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final AchievementProgress a;
  const _AchievementCard({required this.a});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final locked = !a.claimed && (a.progress == 0.0);

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Container(
                  width: double.infinity,
                  height: 82,
                  decoration: BoxDecoration(
                    color: locked
                        ? cs.outlineVariant.withValues(alpha: 0.35)
                        : const Color(0xFF58CC02).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: locked
                        ? Icon(Icons.lock_outline, size: 36, color: cs.onSurfaceVariant)
                        : Text(a.emoji, style: const TextStyle(fontSize: 40)),
                  ),
                ),
                if (!locked)
                  Container(
                    margin: const EdgeInsets.all(4),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'LVL ${a.level}',
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              a.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.fredoka(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: locked ? cs.onSurfaceVariant : cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              a.description,
              style: GoogleFonts.nunito(fontSize: 10, color: cs.onSurfaceVariant, height: 1.3),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            if (a.claimed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF58CC02),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  'UNLOCKED',
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: a.progress,
                  backgroundColor: cs.outlineVariant.withValues(alpha: 0.4),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF42A5F5)),
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                a.progressLabel,
                style: GoogleFonts.nunito(fontSize: 10, color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
