import 'package:flutter/material.dart';

class HabitIconOption {
  const HabitIconOption({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Curated constant icon catalog.
/// Looking up icons from this const list preserves Flutter's `--tree-shake-icons`
/// optimization in release APK builds (never constructs non-const IconData).
const List<HabitIconOption> kHabitIcons = [
  HabitIconOption(label: 'Default', icon: Icons.check_circle_outline_rounded),
  HabitIconOption(label: 'Water', icon: Icons.water_drop_rounded),
  HabitIconOption(label: 'Fitness', icon: Icons.fitness_center_rounded),
  HabitIconOption(label: 'Run', icon: Icons.directions_run_rounded),
  HabitIconOption(label: 'Read', icon: Icons.menu_book_rounded),
  HabitIconOption(label: 'Study', icon: Icons.school_rounded),
  HabitIconOption(label: 'Code', icon: Icons.code_rounded),
  HabitIconOption(label: 'Meditate', icon: Icons.self_improvement_rounded),
  HabitIconOption(label: 'Sleep', icon: Icons.bedtime_rounded),
  HabitIconOption(label: 'Food', icon: Icons.restaurant_rounded),
  HabitIconOption(label: 'Music', icon: Icons.music_note_rounded),
  HabitIconOption(label: 'Write', icon: Icons.edit_note_rounded),
  HabitIconOption(label: 'Heart', icon: Icons.favorite_rounded),
  HabitIconOption(label: 'Money', icon: Icons.savings_rounded),
  HabitIconOption(label: 'Clean', icon: Icons.cleaning_services_rounded),
  HabitIconOption(label: 'No Bad', icon: Icons.block_rounded),
];

/// Resolves a stored [codePoint] to a compile-time constant [IconData], or null.
IconData? resolveHabitIcon(int codePoint) {
  if (codePoint == 0) return null;
  for (final option in kHabitIcons) {
    if (option.icon.codePoint == codePoint) {
      return option.icon;
    }
  }
  return null;
}

class HabitTemplate {
  const HabitTemplate({
    required this.title,
    required this.subtitle,
    required this.timeOfDay,
    required this.goalType,
    required this.goalValue,
    required this.colorHex,
    required this.bgColorHex,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final String timeOfDay;
  final String goalType;
  final int goalValue;
  final int colorHex;
  final int bgColorHex;
  final IconData icon;
}

const List<HabitTemplate> kStarterHabitTemplates = [
  HabitTemplate(
    title: 'Hydrate',
    subtitle: 'Drink 8 glasses of water',
    timeOfDay: 'Anytime',
    goalType: 'repeat',
    goalValue: 8,
    colorHex: 0xFF42A5F5,
    bgColorHex: 0xFF1976D2,
    icon: Icons.water_drop_rounded,
  ),
  HabitTemplate(
    title: 'Morning Stretch',
    subtitle: '10 min mobility warmup',
    timeOfDay: 'Morning',
    goalType: 'duration',
    goalValue: 10,
    colorHex: 0xFF58CC02,
    bgColorHex: 0xFF58A700,
    icon: Icons.self_improvement_rounded,
  ),
  HabitTemplate(
    title: 'Read 15 Minutes',
    subtitle: 'Grow your mind daily',
    timeOfDay: 'Evening',
    goalType: 'duration',
    goalValue: 15,
    colorHex: 0xFFAB47BC,
    bgColorHex: 0xFF7B1FA2,
    icon: Icons.menu_book_rounded,
  ),
  HabitTemplate(
    title: 'No Doomscrolling',
    subtitle: 'Stay present & focused',
    timeOfDay: 'Anytime',
    goalType: 'negative',
    goalValue: 0,
    colorHex: 0xFFEF5350,
    bgColorHex: 0xFFD32F2F,
    icon: Icons.block_rounded,
  ),
];
