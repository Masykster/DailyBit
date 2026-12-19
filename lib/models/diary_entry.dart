class DiaryEntry {
  DiaryEntry({
    required this.id,
    this.date = '',
    this.dateLabel = '',
    this.emoji = '',
    this.emojiColorHex = 0,
    this.moodLevel = 3,
    this.title = '',
    this.body = '',
  });

  final int id;
  String date; // ISO 'YYYY-MM-DD'
  String dateLabel; // E.g., 'Monday, Oct 24'
  String emoji;
  int emojiColorHex;
  int moodLevel; // 1=Horrible, 2=Sad, 3=Neutral, 4=Happy, 5=Amazing
  String title;
  String body;

  Map<String, Object?> toMap({bool includeId = true}) => <String, Object?>{
        if (includeId) 'id': id,
        'date': date,
        'dateLabel': dateLabel,
        'emoji': emoji,
        'emojiColorHex': emojiColorHex,
        'moodLevel': moodLevel,
        'title': title,
        'body': body,
      };

  factory DiaryEntry.fromMap(Map<String, Object?> map) => DiaryEntry(
        id: (map['id'] as int?) ?? 0,
        date: (map['date'] as String?) ?? '',
        dateLabel: (map['dateLabel'] as String?) ?? '',
        emoji: (map['emoji'] as String?) ?? '',
        emojiColorHex: (map['emojiColorHex'] as int?) ?? 0,
        moodLevel: ((map['moodLevel'] as int?) ?? 3).clamp(1, 5),
        title: (map['title'] as String?) ?? '',
        body: (map['body'] as String?) ?? '',
      );
}
