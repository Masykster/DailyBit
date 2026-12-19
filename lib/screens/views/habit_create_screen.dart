import 'package:chiclet/chiclet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/habit_icons.dart';
import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../utils/app_toast.dart';
import 'habit_type_selector_sheet.dart';

class HabitCreateScreen extends StatefulWidget {
  final Habit? habit;
  final HabitType? presetType;

  const HabitCreateScreen({super.key, this.habit, this.presetType});

  @override
  State<HabitCreateScreen> createState() => _HabitCreateScreenState();
}

class _HabitCreateScreenState extends State<HabitCreateScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;

  int _selectedBgColorHex = 0xFF58A700;
  int _selectedFgColorHex = 0xFF58CC02;
  int _selectedIconCodePoint = 0;
  String _timeOfDay = 'Anytime';
  String _goalType = 'off';
  int _goalValue = 0;
  int _scheduleDaysMask = Habit.allDaysMask;
  bool _isCurrentFocus = false;

  static const List<String> _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  static const List<Map<String, int>> _palettes = [
    {'bg': 0xFF58A700, 'fg': 0xFF58CC02}, // Green
    {'bg': 0xFF1976D2, 'fg': 0xFF42A5F5}, // Blue
    {'bg': 0xFFF57F17, 'fg': 0xFFFFCA28}, // Yellow
    {'bg': 0xFFD32F2F, 'fg': 0xFFEF5350}, // Red
    {'bg': 0xFF7B1FA2, 'fg': 0xFFAB47BC}, // Purple
    {'bg': 0xFFE65100, 'fg': 0xFFFFA726}, // Orange
    {'bg': 0xFF455A64, 'fg': 0xFF78909C}, // Blue Grey
  ];

  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    final existing = widget.habit;
    _selectedBgColorHex = existing?.bgColorHex ?? _selectedBgColorHex;
    _selectedFgColorHex = existing?.colorHex ?? _selectedFgColorHex;
    _selectedIconCodePoint = existing?.iconCodePoint ?? 0;
    _timeOfDay = existing?.timeOfDay ?? _timeOfDay;
    _goalType = existing?.goalType ?? _goalType;
    _goalValue = existing?.goalValue ?? _goalValue;
    _scheduleDaysMask = existing?.scheduleDaysMask ?? Habit.allDaysMask;
    _isCurrentFocus = existing?.isCurrentFocus ?? false;

    if (existing != null && _goalType == 'one_time') {
      try {
        _selectedDate = DateFormat('MMM d, yyyy').parse(_timeOfDay);
      } catch (_) {
        _selectedDate = DateTime.now();
      }
    }

    if (existing == null && widget.presetType != null) {
      if (widget.presetType == HabitType.negative) {
        _selectedBgColorHex = 0xFFD32F2F;
        _selectedFgColorHex = 0xFFEF5350;
        _goalType = 'negative';
        _selectedIconCodePoint = Icons.block_rounded.codePoint;
      } else if (widget.presetType == HabitType.oneTime) {
        _selectedBgColorHex = 0xFF1976D2;
        _selectedFgColorHex = 0xFF42A5F5;
        _goalType = 'one_time';
        _timeOfDay = DateFormat('MMM d, yyyy').format(_selectedDate);
      }
    }

    _titleController = TextEditingController(text: existing?.title ?? '');
    _subtitleController = TextEditingController(text: existing?.subtitle ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  String _defaultSubtitle() {
    if (_goalType == 'negative') return 'You Can Do It! Fight For It!';
    if (_goalType == 'one_time') return 'One-time event';
    if (_scheduleDaysMask == Habit.allDaysMask) return 'Daily';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final active = <String>[];
    for (var i = 0; i < 7; i++) {
      if ((_scheduleDaysMask & (1 << i)) != 0) active.add(names[i]);
    }
    return active.join(', ');
  }

  void _saveHabit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      AppToast.warning(context, 'Nama habit tidak boleh kosong');
      return;
    }

    HapticFeedback.mediumImpact();
    final provider = context.read<HabitProvider>();
    final subtitleText = _subtitleController.text.trim().isNotEmpty
        ? _subtitleController.text.trim()
        : _defaultSubtitle();

    if (widget.habit == null) {
      final newHabit = Habit(
        id: 0,
        title: title,
        subtitle: subtitleText,
        iconCodePoint: _selectedIconCodePoint,
        colorHex: _selectedFgColorHex,
        bgColorHex: _selectedBgColorHex,
        isCurrentFocus: _isCurrentFocus,
        timeOfDay: _timeOfDay,
        goalType: _goalType,
        goalValue: _goalValue,
        scheduleDaysMask: _scheduleDaysMask,
        createdAt: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      );
      provider.addHabit(newHabit);
    } else {
      final updated = widget.habit!.copyWith(
        title: title,
        subtitle: subtitleText,
        iconCodePoint: _selectedIconCodePoint,
        colorHex: _selectedFgColorHex,
        bgColorHex: _selectedBgColorHex,
        isCurrentFocus: _isCurrentFocus,
        timeOfDay: _timeOfDay,
        goalType: _goalType,
        goalValue: _goalValue,
        scheduleDaysMask: _scheduleDaysMask,
      );
      provider.updateHabit(updated);
    }
    if (mounted) AppToast.success(context, 'Habit berhasil disimpan!');
    Navigator.pop(context);
  }

  void _toggleArchive() {
    final habit = widget.habit;
    if (habit == null) return;
    HapticFeedback.lightImpact();
    context.read<HabitProvider>().toggleArchiveHabit(habit);
    AppToast.info(
      context,
      habit.isArchived ? 'Habit dipulihkan dari arsip' : 'Habit diarsipkan',
    );
    Navigator.pop(context);
  }

  void _confirmDeleteHabit() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Habit', style: GoogleFonts.fredoka(fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to delete "${widget.habit!.title}"?',
          style: GoogleFonts.nunito(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.nunito()),
          ),
          TextButton(
            onPressed: () {
              context.read<HabitProvider>().deleteHabit(widget.habit!.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
              AppToast.success(context, 'Habit deleted!');
            },
            child: Text(
              'Delete',
              style: GoogleFonts.nunito(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleWeekday(int dayIndex) {
    final bit = 1 << dayIndex;
    final isCurrentlyOn = (_scheduleDaysMask & bit) != 0;
    final next = isCurrentlyOn ? (_scheduleDaysMask & ~bit) : (_scheduleDaysMask | bit);
    if (next == 0) return; // Require at least 1 scheduled day
    HapticFeedback.selectionClick();
    setState(() => _scheduleDaysMask = next);
  }

  void _showColorPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            children: _palettes.map((p) {
              final isSelected = p['bg'] == _selectedBgColorHex;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedBgColorHex = p['bg']!;
                    _selectedFgColorHex = p['fg']!;
                  });
                  Navigator.pop(ctx);
                },
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Color(p['fg']!),
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 3)
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _showGoalPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Text('Daily goal', style: GoogleFonts.fredoka(fontSize: 20, fontWeight: FontWeight.bold)),
              ListTile(
                title: const Text('Off', textAlign: TextAlign.center),
                onTap: () {
                  setState(() {
                    _goalType = 'off';
                    _goalValue = 0;
                  });
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Duration', textAlign: TextAlign.center),
                onTap: () {
                  Navigator.pop(ctx);
                  _showDurationPicker();
                },
              ),
              ListTile(
                title: const Text('Repeat', textAlign: TextAlign.center),
                onTap: () {
                  Navigator.pop(ctx);
                  _showGoalTimesPicker();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDurationPicker() {
    final initialMins = _goalType == 'duration' ? _goalValue.clamp(1, 120) : 15;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WheelPickerSheet(
        title: 'Duration (Minutes)',
        itemCount: 120,
        initialValue: initialMins,
        unitLabel: 'min',
        onSaved: (value) {
          setState(() {
            _goalType = 'duration';
            _goalValue = value;
          });
        },
      ),
    );
  }

  void _showGoalTimesPicker() {
    final initialReps = _goalType == 'repeat' ? _goalValue.clamp(1, 50) : 2;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WheelPickerSheet(
        title: 'Goal (Times)',
        itemCount: 50,
        initialValue: initialReps,
        unitLabel: 'times',
        onSaved: (value) {
          setState(() {
            _goalType = 'repeat';
            _goalValue = value;
          });
        },
      ),
    );
  }

  Gradient _getGradientForFilter(String value) {
    switch (value.toLowerCase()) {
      case 'morning':
        return const LinearGradient(
          colors: [Color(0xFFFF9A9E), Color(0xFFA1C4FD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'afternoon':
        return const LinearGradient(
          colors: [Color(0xFF00C6FF), Color(0xFF0072FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'evening':
        return const LinearGradient(
          colors: [Color(0xFF8A2387), Color(0xFFE94057), Color(0xFFF27121)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        return const LinearGradient(
          colors: [Color(0xFF1CB0F6), Color(0xFF1CB0F6)],
        );
    }
  }

  Widget _buildTimeButton(String title, IconData icon) {
    final isSelected = _timeOfDay == title;
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _timeOfDay = title);
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? null : cs.surface,
            gradient: isSelected ? _getGradientForFilter(title) : null,
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? null : Border.all(color: cs.outlineVariant),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: isSelected ? Colors.white : cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                title,
                style: GoogleFonts.fredoka(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDatePicker() {
    DateTime tempDate = _selectedDate;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Choose the date',
                  style: GoogleFonts.fredoka(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 150,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: tempDate,
                    onDateTimeChanged: (DateTime newDate) => tempDate = newDate,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ChicletAnimatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        backgroundColor: Colors.grey.shade600,
                        buttonColor: Colors.grey.shade800,
                        height: 50,
                        borderRadius: 12,
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.fredoka(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ChicletAnimatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedDate = tempDate;
                            _timeOfDay = DateFormat('MMM d, yyyy').format(_selectedDate);
                          });
                          Navigator.pop(ctx);
                        },
                        backgroundColor: const Color(0xFF1877F2),
                        buttonColor: const Color(0xFF1565C0),
                        height: 50,
                        borderRadius: 12,
                        child: Text(
                          'SAVE',
                          style: GoogleFonts.fredoka(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String goalText = 'Off';
    if (_goalType == 'duration') goalText = '$_goalValue min';
    if (_goalType == 'repeat') goalText = '$_goalValue times';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: cs.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Input
            TextField(
              controller: _titleController,
              style: GoogleFonts.fredoka(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: cs.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Habit name',
                hintStyle: GoogleFonts.fredoka(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                ),
                border: InputBorder.none,
                suffixIcon: Icon(Icons.edit, color: cs.onSurfaceVariant),
              ),
            ),
            TextField(
              controller: _subtitleController,
              style: GoogleFonts.nunito(fontSize: 15, color: cs.onSurfaceVariant),
              decoration: InputDecoration(
                hintText: 'Short motivation / subtitle (optional)',
                hintStyle: GoogleFonts.nunito(
                  fontSize: 14,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),

            // Icon Picker
            Text(
              'ICON',
              style: GoogleFonts.fredoka(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kHabitIcons.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final option = kHabitIcons[index];
                  final codePoint = index == 0 ? 0 : option.icon.codePoint;
                  final isSelected = _selectedIconCodePoint == codePoint;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIconCodePoint = codePoint);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isSelected ? Color(_selectedFgColorHex) : cs.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? Color(_selectedFgColorHex) : cs.outlineVariant,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        option.icon,
                        color: isSelected ? Colors.white : cs.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Color & Current Focus
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                children: [
                  InkWell(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    onTap: _showColorPicker,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Color',
                            style: GoogleFonts.fredoka(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: cs.onSurface,
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Color(_selectedFgColorHex),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  SwitchListTile(
                    value: _isCurrentFocus,
                    activeThumbColor: const Color(0xFF58CC02),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    title: Text(
                      'Pin as Current Focus',
                      style: GoogleFonts.fredoka(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: cs.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Show as top hero card on Home',
                      style: GoogleFonts.nunito(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _isCurrentFocus = val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (_goalType != 'one_time') ...[
              Text(
                'SCHEDULE DAYS',
                style: GoogleFonts.fredoka(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final active = (_scheduleDaysMask & (1 << i)) != 0;
                  return GestureDetector(
                    onTap: () => _toggleWeekday(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? Color(_selectedFgColorHex) : cs.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? Color(_selectedFgColorHex) : cs.outlineVariant,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _dayLetters[i],
                        style: GoogleFonts.fredoka(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
            ],

            if (_goalType != 'negative' && _goalType != 'one_time') ...[
              Text(
                'DO IT AT',
                style: GoogleFonts.fredoka(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildTimeButton('Anytime', Icons.access_time),
                  _buildTimeButton('Morning', Icons.wb_sunny_outlined),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildTimeButton('Afternoon', Icons.wb_twilight),
                  _buildTimeButton('Evening', Icons.nights_stay_outlined),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'DAILY GOAL',
                style: GoogleFonts.fredoka(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: InkWell(
                  onTap: _showGoalPicker,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Goal',
                        style: GoogleFonts.fredoka(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: cs.onSurface,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            goalText,
                            style: GoogleFonts.nunito(fontSize: 14, color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 36),
            ],

            if (_goalType == 'one_time') ...[
              Text(
                'WHEN',
                style: GoogleFonts.fredoka(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: InkWell(
                  onTap: _showDatePicker,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Do it at',
                        style: GoogleFonts.fredoka(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: cs.onSurface,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            _timeOfDay,
                            style: GoogleFonts.nunito(fontSize: 14, color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 36),
            ],

            // Save Button
            ChicletAnimatedButton(
              onPressed: _saveHabit,
              backgroundColor: const Color(0xFF1877F2),
              buttonColor: const Color(0xFF1565C0),
              width: double.infinity,
              height: 56,
              borderRadius: 12,
              child: Text(
                'SAVE',
                style: GoogleFonts.fredoka(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            if (widget.habit != null) ...[
              const SizedBox(height: 12),
              ChicletOutlinedAnimatedButton(
                onPressed: _toggleArchive,
                backgroundColor: cs.surface,
                borderColor: Colors.orange,
                buttonColor: Colors.orange.shade200,
                width: double.infinity,
                height: 52,
                borderRadius: 12,
                child: Text(
                  widget.habit!.isArchived ? 'UNARCHIVE HABIT' : 'ARCHIVE HABIT',
                  style: GoogleFonts.fredoka(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ChicletAnimatedButton(
                onPressed: _confirmDeleteHabit,
                backgroundColor: const Color(0xFFD32F2F),
                buttonColor: const Color(0xFFB71C1C),
                width: double.infinity,
                height: 52,
                borderRadius: 12,
                child: Text(
                  'DELETE HABIT',
                  style: GoogleFonts.fredoka(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _WheelPickerSheet extends StatefulWidget {
  const _WheelPickerSheet({
    required this.title,
    required this.itemCount,
    required this.initialValue,
    required this.unitLabel,
    required this.onSaved,
  });

  final String title;
  final int itemCount;
  final int initialValue;
  final String unitLabel;
  final ValueChanged<int> onSaved;

  @override
  State<_WheelPickerSheet> createState() => _WheelPickerSheetState();
}

class _WheelPickerSheetState extends State<_WheelPickerSheet> {
  late final FixedExtentScrollController _scrollController;
  late int _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.initialValue.clamp(1, widget.itemCount);
    _scrollController = FixedExtentScrollController(initialItem: _selectedValue - 1);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              style: GoogleFonts.fredoka(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 150,
              child: CupertinoPicker(
                scrollController: _scrollController,
                itemExtent: 40.0,
                onSelectedItemChanged: (int index) => _selectedValue = index + 1,
                children: List<Widget>.generate(widget.itemCount, (int index) {
                  return Center(
                    child: Text(
                      '${index + 1} ${widget.unitLabel}',
                      style: GoogleFonts.nunito(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 24),
            ChicletAnimatedButton(
              onPressed: () {
                widget.onSaved(_selectedValue);
                Navigator.pop(context);
              },
              backgroundColor: const Color(0xFF6B9B85),
              buttonColor: const Color(0xFF4CA020),
              width: double.infinity,
              child: Text(
                'SAVE',
                style: GoogleFonts.fredoka(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
