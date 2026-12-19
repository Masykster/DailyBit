import 'package:chiclet/chiclet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/habit_icons.dart';
import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../utils/app_toast.dart';
import '../../widgets/chiclet_habit_card.dart';
import '../../widgets/home_widgets.dart';
import 'habit_create_screen.dart';
import 'habit_type_selector_sheet.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final PageController _weekController;
  String _selectedTimeFilter = 'anytime';

  List<DateTime> _weekDays(int weekOffset) {
    final today = DateTime.now();
    final sunday = today.subtract(Duration(days: today.weekday % 7));
    final weekStart = sunday.add(Duration(days: weekOffset * 7));
    return List.generate(7, (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i));
  }

  @override
  void initState() {
    super.initState();
    _weekController = PageController(initialPage: 1000);
  }

  @override
  void dispose() {
    _weekController.dispose();
    super.dispose();
  }

  String _headerTitle(DateTime selected) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final selDate = DateTime(selected.year, selected.month, selected.day);
    final diff = selDate.difference(todayDate).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == -1) return 'YESTERDAY';
    if (diff == 1) return 'TOMORROW';
    return DateFormat('MMM d').format(selected).toUpperCase();
  }

  String _headerSubtitle(DateTime selected) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final selDate = DateTime(selected.year, selected.month, selected.day);
    final diff = selDate.difference(todayDate).inDays;
    if (diff == 0) return DateFormat('MMM d').format(selected);
    return DateFormat('EEEE').format(selected);
  }

  Future<void> _addFromTemplate(HabitProvider provider, HabitTemplate tpl) async {
    await HapticFeedback.lightImpact();
    await provider.addHabit(
      Habit(
        id: 0,
        title: tpl.title,
        subtitle: tpl.subtitle,
        iconCodePoint: tpl.icon.codePoint,
        colorHex: tpl.colorHex,
        bgColorHex: tpl.bgColorHex,
        timeOfDay: tpl.timeOfDay,
        goalType: tpl.goalType,
        goalValue: tpl.goalValue,
        createdAt: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      ),
    );
    if (mounted) {
      AppToast.success(context, '"${tpl.title}" ditambahkan!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF58CC02)));
    }

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final selectedDate = provider.selectedDate;
    final selDate = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final isFuture = selDate.isAfter(todayDate);

    final visibleHabits = provider.habitsForDate(selectedDate);
    final focusHabits = visibleHabits.where((h) => h.isCurrentFocus).toList();
    final normalHabits = visibleHabits.where((h) => !h.isCurrentFocus).toList();
    final habitSections = _buildHabitSections(normalHabits, provider, isFuture);
    final progress = provider.selectedDateProgress;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            _buildHeader(provider),
            const SizedBox(height: 16),
            WeekSelector(
              controller: _weekController,
              provider: provider,
              weekDaysBuilder: _weekDays,
            ),
            const SizedBox(height: 18),
            if (progress.total > 0) ...[
              _DailyProgressBanner(
                completed: progress.completed,
                total: progress.total,
                ratio: progress.ratio,
              ),
              const SizedBox(height: 18),
            ],
            TimeFilterRow(
              selectedFilter: _selectedTimeFilter,
              onFilterChanged: (value) => setState(() => _selectedTimeFilter = value),
            ),
            const SizedBox(height: 20),
            if (focusHabits.isNotEmpty) ...[
              ChicletHabitCard(
                habit: focusHabits.first,
                provider: provider,
                isHero: true,
                isFuture: isFuture,
              ),
              const SizedBox(height: 16),
            ],
            ...habitSections,
            if (provider.activeHabits.isEmpty) ...[
              _EmptyTemplatesCard(
                onSelectTemplate: (tpl) => _addFromTemplate(provider, tpl),
              ),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 8),
            _buildCreateHabitButton(context),
            const SizedBox(height: 24),
          ].animate(interval: 40.ms).fade(duration: 300.ms).slideY(begin: 0.06, curve: Curves.easeOutQuad),
        ),
      ),
    );
  }

  List<Widget> _buildHabitSections(
    List<Habit> normalHabits,
    HabitProvider provider,
    bool isFuture,
  ) {
    List<Widget> buildSection(String title, FaIconData icon, Color color, List<Habit> habits) {
      if (habits.isEmpty) return [];
      return [
        HabitSectionTitle(title: title, icon: icon, color: color),
        ...habits.map(
          (habit) => Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: ChicletHabitCard(habit: habit, provider: provider, isFuture: isFuture),
          ),
        ),
      ];
    }

    final sections = <Widget>[];
    if (_selectedTimeFilter == 'anytime') {
      final morning = normalHabits.where((h) => h.timeOfDay.toLowerCase() == 'morning').toList();
      final afternoon = normalHabits.where((h) => h.timeOfDay.toLowerCase() == 'afternoon').toList();
      final evening = normalHabits.where((h) => h.timeOfDay.toLowerCase() == 'evening').toList();
      final anytime = normalHabits
          .where((h) => !['morning', 'afternoon', 'evening'].contains(h.timeOfDay.toLowerCase()))
          .toList();

      sections.addAll([
        ...buildSection('ANYTIME ROUTINE', FontAwesomeIcons.clock, Colors.blue, anytime),
        ...buildSection('MORNING ROUTINE', FontAwesomeIcons.cloudSun, Colors.orange, morning),
        ...buildSection('AFTERNOON ROUTINE', FontAwesomeIcons.sun, Colors.amber, afternoon),
        ...buildSection('EVENING ROUTINE', FontAwesomeIcons.moon, Colors.indigo, evening),
      ]);
    } else {
      final filtered =
          normalHabits.where((h) => h.timeOfDay.toLowerCase() == _selectedTimeFilter).toList();
      FaIconData icon = FontAwesomeIcons.clock;
      Color color = Colors.blue;
      if (_selectedTimeFilter == 'morning') {
        icon = FontAwesomeIcons.cloudSun;
        color = Colors.orange;
      } else if (_selectedTimeFilter == 'afternoon') {
        icon = FontAwesomeIcons.sun;
        color = Colors.amber;
      } else if (_selectedTimeFilter == 'evening') {
        icon = FontAwesomeIcons.moon;
        color = Colors.indigo;
      }
      sections.addAll(buildSection('${_selectedTimeFilter.toUpperCase()} ROUTINE', icon, color, filtered));
    }
    return sections;
  }

  Widget _buildHeader(HabitProvider provider) {
    final cs = Theme.of(context).colorScheme;
    final selected = provider.selectedDate;
    final title = _headerTitle(selected);
    final subtitle = _headerSubtitle(selected);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.fredoka(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  provider.isStreakActiveToday
                      ? 'assets/icons/fire-streak.svg'
                      : 'assets/icons/streak_fire_inactive.svg',
                  width: 28,
                  height: 28,
                ),
                const SizedBox(width: 4),
                Text(
                  '${provider.currentStreak}',
                  style: GoogleFonts.fredoka(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: provider.isStreakActiveToday
                        ? const Color(0xFFFF9600)
                        : Colors.grey.shade400,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _openCreateSheet(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF1877F2),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1877F2).withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: FaIcon(FontAwesomeIcons.plus, color: Colors.white, size: 18),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openCreateSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => HabitTypeSelectorSheet(
        onProceed: (type) {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => HabitCreateScreen(presetType: type)),
          );
        },
      ),
    );
  }

  Widget _buildCreateHabitButton(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ChicletOutlinedAnimatedButton(
      onPressed: () => _openCreateSheet(context),
      width: double.infinity,
      height: 56,
      buttonHeight: 4,
      borderRadius: 12,
      borderColor: cs.outlineVariant,
      buttonColor: cs.outlineVariant,
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(color: Color(0xFF58CC02), shape: BoxShape.circle),
            child: const Center(
              child: FaIcon(FontAwesomeIcons.plus, color: Colors.white, size: 14),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'CREATE A NEW HABIT',
            style: GoogleFonts.fredoka(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyProgressBanner extends StatelessWidget {
  const _DailyProgressBanner({
    required this.completed,
    required this.total,
    required this.ratio,
  });

  final int completed;
  final int total;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = (ratio * 100).round();
    final isPerfect = completed >= total && total > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isPerfect
            ? const Color(0xFF58CC02).withValues(alpha: 0.14)
            : cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPerfect ? const Color(0xFF58CC02) : cs.outlineVariant,
          width: isPerfect ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isPerfect ? 'All habits done today! 🎉' : 'Daily Progress',
                style: GoogleFonts.fredoka(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isPerfect ? const Color(0xFF4CA020) : cs.onSurface,
                ),
              ),
              Text(
                '$completed / $total ($pct%)',
                style: GoogleFonts.fredoka(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF58CC02),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: cs.outlineVariant.withValues(alpha: 0.4),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF58CC02)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTemplatesCard extends StatelessWidget {
  const _EmptyTemplatesCard({required this.onSelectTemplate});

  final ValueChanged<HabitTemplate> onSelectTemplate;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Start with a quick habit',
            style: GoogleFonts.fredoka(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap any starter below to add it in 1 click, or create your own.',
            style: GoogleFonts.nunito(fontSize: 13, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kStarterHabitTemplates.map((tpl) {
              return ActionChip(
                avatar: Icon(tpl.icon, size: 18, color: Color(tpl.colorHex)),
                label: Text(
                  tpl.title,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                backgroundColor: Color(tpl.colorHex).withValues(alpha: 0.1),
                side: BorderSide(color: Color(tpl.colorHex).withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onPressed: () => onSelectTemplate(tpl),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
