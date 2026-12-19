import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/habit_analytics.dart';
import '../../models/diary_entry.dart';
import '../../providers/diary_provider.dart';
import '../../providers/habit_provider.dart';
import '../../widgets/diary_widgets.dart';
import 'diary_editor_screen.dart';

class DiaryView extends StatefulWidget {
  const DiaryView({super.key});

  @override
  State<DiaryView> createState() => _DiaryViewState();
}

class _DiaryViewState extends State<DiaryView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _dayFilter;
  int? _moodFilter;
  bool _showAllEntries = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openEditor(BuildContext context, {DiaryEntry? editEntry}) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => DiaryEditorScreen(editEntry: editEntry),
      ),
    );
  }

  void _showDetailDialog(BuildContext context, DiaryEntry entry) {
    final moodInfo = kMoodData[entry.moodLevel.clamp(1, 5) - 1];
    final cs = Theme.of(context).colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cs.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            buildEmoji(entry.emoji, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                entry.title.isNotEmpty ? entry.title : entry.dateLabel,
                style: GoogleFonts.fredoka(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: cs.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(moodInfo['color'] as int).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        buildEmoji(moodInfo['asset'] as String, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          moodInfo['label'] as String,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(moodInfo['color'] as int),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entry.dateLabel,
                    style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                entry.body.isNotEmpty ? entry.body : '(no notes)',
                style: GoogleFonts.nunito(fontSize: 14, color: cs.onSurface, height: 1.6),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CLOSE', style: GoogleFonts.nunito(color: Colors.grey, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openEditor(context, editEntry: entry);
            },
            icon: const Icon(Icons.edit, size: 16),
            label: Text('EDIT', style: GoogleFonts.fredoka(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF58CC02),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  void _showCardMenu(BuildContext context, DiaryEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.visibility_outlined, color: Color(0xFF58CC02)),
              title: Text('View Detail', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showDetailDialog(context, entry);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Color(0xFF1CB0F6)),
              title: Text('Edit', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _openEditor(context, editEntry: entry);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: Text('Delete', style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(sheetCtx);
                context.read<DiaryProvider>().deleteDiaryEntry(entry.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  List<DiaryEntry> _applyFilters(List<DiaryEntry> entries) {
    final now = DateTime.now();
    final today = DateFormat('yyyy-MM-dd').format(now);
    final yesterday = DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 1)));
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    final q = _searchQuery.trim().toLowerCase();

    return entries.where((e) {
      if (_dayFilter != null) {
        if (_dayFilter == 0 && e.date != today) return false;
        if (_dayFilter == 1 && e.date != yesterday) return false;
        if (_dayFilter == 2) {
          final entryDate = DateTime.tryParse(e.date);
          if (entryDate == null || entryDate.isBefore(sevenDaysAgo)) return false;
        }
      }
      if (_moodFilter != null && e.moodLevel != _moodFilter) return false;
      if (q.isNotEmpty) {
        final matchTitle = e.title.toLowerCase().contains(q);
        final matchBody = e.body.toLowerCase().contains(q);
        if (!matchTitle && !matchBody) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiaryProvider>();
    final cs = Theme.of(context).colorScheme;

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF58CC02)));
    }

    final filtered = _applyFilters(provider.diaryEntries);
    final visibleEntries = _showAllEntries ? filtered : filtered.take(10).toList();
    final moodTrend = HabitAnalytics.moodSparkline(provider.diaryEntries, days: 14);

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                _buildHeader(),
                const SizedBox(height: 20),
                WriteNoteCard(onTap: () => _openEditor(context)),
                const SizedBox(height: 16),

                // ─── SEARCH BAR ───
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: GoogleFonts.nunito(fontSize: 14, color: cs.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Search thoughts & notes...',
                    hintStyle: GoogleFonts.nunito(fontSize: 14, color: cs.onSurfaceVariant),
                    prefixIcon: Icon(Icons.search_rounded, color: cs.onSurfaceVariant, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, size: 18, color: cs.onSurfaceVariant),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: cs.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: cs.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: cs.outlineVariant),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ─── 14-DAY MOOD SPARKLINE ───
                if (provider.diaryEntries.isNotEmpty) ...[
                  _MoodSparklineCard(points: moodTrend),
                  const SizedBox(height: 16),
                ],

                DiaryFilterSection(
                  dayFilter: _dayFilter,
                  moodFilter: _moodFilter,
                  onDayChanged: (v) => setState(() => _dayFilter = v),
                  onMoodChanged: (v) => setState(() => _moodFilter = v),
                ),
                const SizedBox(height: 22),
                _buildSectionTitle('Recent Thoughts'),
                const SizedBox(height: 18),
                if (visibleEntries.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        _searchQuery.isNotEmpty
                            ? 'No entries match "$_searchQuery"'
                            : 'No entries yet. Start writing!',
                        style: GoogleFonts.nunito(color: cs.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...visibleEntries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: DiaryEntryCard(
                        entry: entry,
                        onTap: () => _showDetailDialog(context, entry),
                        onMenuTap: () => _showCardMenu(context, entry),
                      ),
                    ),
                  ),
                if (!_showAllEntries && filtered.length > 10)
                  ViewAllHistoryButton(
                    onTap: () => setState(() => _showAllEntries = true),
                  ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 24,
          right: 20,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF58CC02).withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: FloatingActionButton(
              onPressed: () => _openEditor(context),
              backgroundColor: const Color(0xFF58CC02),
              elevation: 0,
              shape: const CircleBorder(),
              child: const Center(
                child: FaIcon(FontAwesomeIcons.penToSquare, color: Colors.white, size: 24),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF58CC02).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: FaIcon(FontAwesomeIcons.leaf, color: Color(0xFF58CC02), size: 18),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Daily Diary',
              style: GoogleFonts.fredoka(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
        Selector<HabitProvider, ({int streak, bool active})>(
          selector: (_, hp) => (streak: hp.currentStreak, active: hp.isStreakActiveToday),
          builder: (_, data, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                data.active
                    ? 'assets/icons/fire-streak.svg'
                    : 'assets/icons/streak_fire_inactive.svg',
                width: 24,
                height: 24,
              ),
              const SizedBox(width: 4),
              Text(
                '${data.streak}',
                style: GoogleFonts.fredoka(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: data.active ? const Color(0xFFFF9600) : Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text(
          title,
          style: GoogleFonts.fredoka(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Divider(color: cs.outlineVariant, thickness: 1)),
      ],
    );
  }
}

class _MoodSparklineCard extends StatelessWidget {
  const _MoodSparklineCard({required this.points});

  final List<MoodTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final logged = points.where((p) => p.averageMood != null).toList();
    final avg = logged.isEmpty
        ? null
        : logged.map((p) => p.averageMood!).reduce((a, b) => a + b) / logged.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '14-Day Mood Trend',
                style: GoogleFonts.fredoka(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              if (avg != null)
                Text(
                  'Avg ${avg.toStringAsFixed(1)} / 5',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1CB0F6),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 64,
            width: double.infinity,
            child: CustomPaint(
              painter: _MoodSparklinePainter(
                points: points,
                lineColor: const Color(0xFF1CB0F6),
                gridColor: cs.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodSparklinePainter extends CustomPainter {
  const _MoodSparklinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
  });

  final List<MoodTrendPoint> points;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // Horizontal reference lines (mood 1, 3, 5)
    for (final frac in const [0.0, 0.5, 1.0]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.length < 2) return;

    final stepX = size.width / (points.length - 1);
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dotPaint = Paint()..color = lineColor;

    final path = Path();
    var hasStarted = false;

    for (var i = 0; i < points.length; i++) {
      final mood = points[i].averageMood;
      if (mood == null) continue;
      final x = i * stepX;
      final norm = ((mood - 1.0) / 4.0).clamp(0.0, 1.0);
      final y = size.height - (norm * (size.height - 12)) - 6;

      if (!hasStarted) {
        path.moveTo(x, y);
        hasStarted = true;
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3.5, dotPaint);
    }

    if (hasStarted) {
      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MoodSparklinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.lineColor != lineColor;
}
