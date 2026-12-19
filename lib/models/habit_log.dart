class HabitLog {
  HabitLog({
    required this.id,
    this.habitId = 0,
    this.date = '',
    this.isCompleted = false,
    this.progress = 0,
  });

  final int id;
  int habitId;
  String date; // Format: YYYY-MM-DD
  bool isCompleted;
  int progress;

  Map<String, Object?> toMap({bool includeId = true}) => <String, Object?>{
        if (includeId) 'id': id,
        'habitId': habitId,
        'date': date,
        'isCompleted': isCompleted ? 1 : 0,
        'progress': progress,
      };

  factory HabitLog.fromMap(Map<String, Object?> map) => HabitLog(
        id: (map['id'] as int?) ?? 0,
        habitId: (map['habitId'] as int?) ?? 0,
        date: (map['date'] as String?) ?? '',
        isCompleted: map['isCompleted'] == 1 || map['isCompleted'] == true,
        progress: (map['progress'] as int?) ?? 0,
      );
}
