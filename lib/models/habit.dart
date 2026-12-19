class Habit {
  /// Bitmask representing all 7 days (Mon=bit0 .. Sun=bit6).
  static const int allDaysMask = 0x7F;

  Habit({
    required this.id,
    this.title = '',
    this.subtitle = '',
    this.iconCodePoint = 0,
    this.iconFontFamily = 'MaterialIcons',
    this.colorHex = 0xFF58CC02,
    this.bgColorHex = 0xFF58A700,
    this.isCurrentFocus = false,
    this.createdAt = '',
    this.timeOfDay = 'Anytime',
    this.goalType = 'off',
    this.goalValue = 0,
    this.scheduleDaysMask = allDaysMask,
    this.isArchived = false,
  });

  final int id;
  String title;
  String subtitle;
  int iconCodePoint;
  String iconFontFamily;
  int colorHex;
  int bgColorHex;
  bool isCurrentFocus;
  String createdAt;
  String timeOfDay;
  String goalType;
  int goalValue;

  /// Weekday schedule bitmask: bit 0 = Monday (`DateTime.monday` == 1) .. bit 6 = Sunday.
  int scheduleDaysMask;
  bool isArchived;

  /// Returns true if this habit is scheduled for [date.weekday] (1=Mon..7=Sun).
  bool isScheduledForWeekday(int weekday) {
    if (weekday < 1 || weekday > 7) return true;
    final mask = scheduleDaysMask == 0 ? allDaysMask : scheduleDaysMask;
    return (mask & (1 << (weekday - 1))) != 0;
  }

  Habit copyWith({
    int? id,
    String? title,
    String? subtitle,
    int? iconCodePoint,
    String? iconFontFamily,
    int? colorHex,
    int? bgColorHex,
    bool? isCurrentFocus,
    String? createdAt,
    String? timeOfDay,
    String? goalType,
    int? goalValue,
    int? scheduleDaysMask,
    bool? isArchived,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      iconFontFamily: iconFontFamily ?? this.iconFontFamily,
      colorHex: colorHex ?? this.colorHex,
      bgColorHex: bgColorHex ?? this.bgColorHex,
      isCurrentFocus: isCurrentFocus ?? this.isCurrentFocus,
      createdAt: createdAt ?? this.createdAt,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      goalType: goalType ?? this.goalType,
      goalValue: goalValue ?? this.goalValue,
      scheduleDaysMask: scheduleDaysMask ?? this.scheduleDaysMask,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) => <String, Object?>{
        if (includeId) 'id': id,
        'title': title,
        'subtitle': subtitle,
        'iconCodePoint': iconCodePoint,
        'iconFontFamily': iconFontFamily,
        'colorHex': colorHex,
        'bgColorHex': bgColorHex,
        'isCurrentFocus': isCurrentFocus ? 1 : 0,
        'createdAt': createdAt,
        'timeOfDay': timeOfDay,
        'goalType': goalType,
        'goalValue': goalValue,
        'scheduleDaysMask': scheduleDaysMask,
        'isArchived': isArchived ? 1 : 0,
      };

  factory Habit.fromMap(Map<String, Object?> map) => Habit(
        id: (map['id'] as int?) ?? 0,
        title: (map['title'] as String?) ?? '',
        subtitle: (map['subtitle'] as String?) ?? '',
        iconCodePoint: (map['iconCodePoint'] as int?) ?? 0,
        iconFontFamily: (map['iconFontFamily'] as String?) ?? 'MaterialIcons',
        colorHex: (map['colorHex'] as int?) ?? 0xFF58CC02,
        bgColorHex: (map['bgColorHex'] as int?) ?? 0xFF58A700,
        isCurrentFocus: map['isCurrentFocus'] == 1 || map['isCurrentFocus'] == true,
        createdAt: (map['createdAt'] as String?) ?? '',
        timeOfDay: (map['timeOfDay'] as String?) ?? 'Anytime',
        goalType: (map['goalType'] as String?) ?? 'off',
        goalValue: (map['goalValue'] as int?) ?? 0,
        scheduleDaysMask: (map['scheduleDaysMask'] as int?) ?? allDaysMask,
        isArchived: map['isArchived'] == 1 || map['isArchived'] == true,
      );
}
