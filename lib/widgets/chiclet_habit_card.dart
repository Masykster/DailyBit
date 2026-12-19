import 'package:chiclet/chiclet.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import '../domain/habit_icons.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../screens/views/habit_create_screen.dart';

/// Full-width chiclet-style habit card with optional icon, per-habit streak pill,
/// haptic feedback, and trailing goal controls.
class ChicletHabitCard extends StatelessWidget {
  final Habit habit;
  final HabitProvider provider;
  final bool isHero;
  final bool isFuture;

  const ChicletHabitCard({
    super.key,
    required this.habit,
    required this.provider,
    this.isHero = false,
    this.isFuture = false,
  });

  @override
  Widget build(BuildContext context) {
    final isChecked = provider.isHabitCompletedOnSelectedDate(habit.id);
    final habitStreak = provider.getHabitStreak(habit.id);
    final resolvedIcon = resolveHabitIcon(habit.iconCodePoint);
    final fgColor = Color(habit.colorHex);
    final bgColor = Color(habit.bgColorHex);
    final canInteract = !isFuture;

    return ChicletAnimatedButton(
      onPressed: canInteract
          ? (habit.goalType == 'off' ||
                  habit.goalType == 'negative' ||
                  habit.goalType == 'one_time')
              ? () {
                  if (!isChecked) {
                    HapticFeedback.mediumImpact();
                  } else {
                    HapticFeedback.lightImpact();
                  }
                  provider.toggleHabitCompletion(habit.id);
                }
              : () {}
          : null,
      width: double.infinity,
      height: 112,
      buttonHeight: 5,
      borderRadius: 12,
      backgroundColor: fgColor,
      buttonColor: bgColor,
      padding: EdgeInsets.zero,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 18, right: 12, top: 14, bottom: 14),
              child: Row(
                children: [
                  if (resolvedIcon != null) ...[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(resolvedIcon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              isHero ? 'CURRENT FOCUS' : 'HABIT',
                              style: GoogleFonts.nunito(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white.withValues(alpha: 0.82),
                                letterSpacing: 1.2,
                              ),
                            ),
                            if (habitStreak > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '🔥 ${habitStreak}d',
                                  style: GoogleFonts.nunito(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          habit.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.fredoka(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          habit.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 2,
            color: Colors.black.withValues(alpha: 0.1),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => HabitCreateScreen(habit: habit)),
                    );
                  },
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: FaIcon(FontAwesomeIcons.penToSquare, color: Colors.white, size: 15),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _TrailingGoalControls(
                  habit: habit,
                  provider: provider,
                  isChecked: isChecked,
                  fgColor: fgColor,
                  isFuture: isFuture,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailingGoalControls extends StatefulWidget {
  final Habit habit;
  final HabitProvider provider;
  final bool isChecked;
  final Color fgColor;
  final bool isFuture;

  const _TrailingGoalControls({
    required this.habit,
    required this.provider,
    required this.isChecked,
    required this.fgColor,
    required this.isFuture,
  });

  @override
  State<_TrailingGoalControls> createState() => _TrailingGoalControlsState();
}

class _TrailingGoalControlsState extends State<_TrailingGoalControls> {
  Future<void> _showTimerPopup(
    BuildContext context,
    Habit habit,
    HabitProvider provider,
    int progressSeconds,
  ) async {
    final totalSeconds = habit.goalValue * 60;
    var latestElapsed = progressSeconds.clamp(0, totalSeconds);

    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: _TimerPopupCard(
          habit: habit,
          initialSecondsElapsed: latestElapsed,
          onElapsedChanged: (elapsed) => latestElapsed = elapsed,
        ),
      ),
    );

    final isComplete = latestElapsed >= totalSeconds;
    if (isComplete) {
      await HapticFeedback.mediumImpact();
    }
    await provider.updateHabitProgress(habit.id, latestElapsed, isComplete);
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final provider = widget.provider;
    final isChecked = widget.isChecked;
    final fgColor = widget.fgColor;
    final isFuture = widget.isFuture;

    if (habit.goalType == 'off' ||
        habit.goalType == 'negative' ||
        habit.goalType == 'one_time') {
      return Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isChecked
              ? Colors.white
              : Colors.white.withValues(alpha: isFuture ? 0.10 : 0.25),
          border: Border.all(
            color: Colors.white.withValues(alpha: isFuture ? 0.3 : 1.0),
            width: 2.5,
          ),
        ),
        child: isChecked
            ? Center(child: FaIcon(FontAwesomeIcons.check, size: 20, color: fgColor))
            : null,
      );
    }

    if (habit.goalType == 'duration') {
      final progressSeconds = provider.getHabitProgressOnSelectedDate(habit.id);
      final totalSeconds = habit.goalValue * 60;
      final remainingSeconds = totalSeconds - progressSeconds;
      final isCompleted = progressSeconds >= totalSeconds;

      String display;
      if (isCompleted) {
        display = 'Done';
      } else if (progressSeconds == 0) {
        display = '${habit.goalValue} min';
      } else {
        final int m = remainingSeconds ~/ 60;
        final int s = remainingSeconds % 60;
        display = '$m:${s.toString().padLeft(2, '0')}';
      }

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            display,
            style: GoogleFonts.nunito(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          if (!isCompleted)
            GestureDetector(
              onTap: isFuture
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      _showTimerPopup(context, habit, provider, progressSeconds);
                    },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: isFuture ? 0.08 : 0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: FaIcon(
                    FontAwesomeIcons.play,
                    color: Colors.white.withValues(alpha: isFuture ? 0.3 : 1.0),
                    size: 14,
                  ),
                ),
              ),
            ),
          if (isCompleted) ...[
            const SizedBox(width: 6),
            _buildCheckCircle(provider, isChecked, fgColor, isFuture),
          ],
        ],
      );
    }

    if (habit.goalType == 'repeat') {
      final progress = provider.getHabitProgressOnSelectedDate(habit.id);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$progress/${habit.goalValue}',
            style: GoogleFonts.nunito(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: isFuture
                ? null
                : () {
                    int newProgress = progress + 1;
                    if (newProgress > habit.goalValue) newProgress = habit.goalValue;
                    final completed = newProgress >= habit.goalValue;
                    if (completed) {
                      HapticFeedback.mediumImpact();
                    } else {
                      HapticFeedback.lightImpact();
                    }
                    provider.updateHabitProgress(habit.id, newProgress, completed);
                  },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: isFuture ? 0.08 : 0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: FaIcon(
                  FontAwesomeIcons.plus,
                  color: Colors.white.withValues(alpha: isFuture ? 0.3 : 1.0),
                  size: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _buildCheckCircle(provider, isChecked, fgColor, isFuture),
        ],
      );
    }

    return const SizedBox();
  }

  Widget _buildCheckCircle(
    HabitProvider provider,
    bool isChecked,
    Color fgColor,
    bool isFuture,
  ) {
    return GestureDetector(
      onTap: isFuture
          ? null
          : () {
              final newCompleted = !isChecked;
              if (newCompleted) {
                HapticFeedback.mediumImpact();
              } else {
                HapticFeedback.lightImpact();
              }
              final int progressValue = newCompleted
                  ? (widget.habit.goalType == 'duration'
                      ? widget.habit.goalValue * 60
                      : widget.habit.goalValue)
                  : 0;
              provider.updateHabitProgress(widget.habit.id, progressValue, newCompleted);
            },
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isChecked
              ? Colors.white
              : Colors.white.withValues(alpha: isFuture ? 0.10 : 0.25),
          border: Border.all(
            color: Colors.white.withValues(alpha: isFuture ? 0.3 : 1.0),
            width: 2.5,
          ),
        ),
        child: isChecked
            ? Center(child: FaIcon(FontAwesomeIcons.check, size: 15, color: fgColor))
            : null,
      ),
    );
  }
}

class _TimerPopupCard extends StatefulWidget {
  final Habit habit;
  final int initialSecondsElapsed;
  final ValueChanged<int> onElapsedChanged;

  const _TimerPopupCard({
    required this.habit,
    required this.initialSecondsElapsed,
    required this.onElapsedChanged,
  });

  @override
  State<_TimerPopupCard> createState() => _TimerPopupCardState();
}

class _TimerPopupCardState extends State<_TimerPopupCard> {
  final CountDownController _controller = CountDownController();
  bool _isPaused = false;
  late final int _totalSeconds;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.habit.goalValue * 60;
  }

  void _toggleTimer() {
    HapticFeedback.lightImpact();
    if (_isPaused) {
      _controller.resume();
    } else {
      _controller.pause();
    }
    setState(() => _isPaused = !_isPaused);
  }

  @override
  Widget build(BuildContext context) {
    final fgColor = Color(widget.habit.colorHex);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(32),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.habit.title,
            style: GoogleFonts.fredoka(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Daily Goal: ${widget.habit.goalValue} min',
            style: GoogleFonts.nunito(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 32),
          CircularCountDownTimer(
            controller: _controller,
            width: 180,
            height: 180,
            duration: _totalSeconds,
            initialDuration: widget.initialSecondsElapsed,
            isReverse: true,
            fillColor: fgColor,
            ringColor: fgColor.withValues(alpha: 0.15),
            strokeWidth: 16,
            strokeCap: StrokeCap.round,
            textStyle: GoogleFonts.nunito(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            autoStart: true,
            onChange: (String time) {
              final parts = time.split(':');
              int? remaining;
              if (parts.length == 2) {
                final m = int.tryParse(parts[0]);
                final s = int.tryParse(parts[1]);
                if (m != null && s != null) remaining = m * 60 + s;
              } else if (parts.length == 3) {
                final h = int.tryParse(parts[0]);
                final m = int.tryParse(parts[1]);
                final s = int.tryParse(parts[2]);
                if (h != null && m != null && s != null) {
                  remaining = h * 3600 + m * 60 + s;
                }
              }
              if (remaining != null) {
                final elapsed = (_totalSeconds - remaining).clamp(0, _totalSeconds);
                widget.onElapsedChanged(elapsed);
              }
            },
            onComplete: () {
              widget.onElapsedChanged(_totalSeconds);
              if (mounted) Navigator.pop(context);
            },
          ),
          const SizedBox(height: 32),
          InkWell(
            onTap: _toggleTimer,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _isPaused ? fgColor : Colors.orange.shade400,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isPaused ? fgColor : Colors.orange.shade400).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: FaIcon(
                  _isPaused ? FontAwesomeIcons.play : FontAwesomeIcons.pause,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isPaused ? 'RESUME' : 'PAUSE',
            style: GoogleFonts.fredoka(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
