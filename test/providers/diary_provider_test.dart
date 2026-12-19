import 'package:dailybit/models/diary_entry.dart';
import 'package:dailybit/providers/diary_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/in_memory_repositories.dart';

void main() {
  late InMemoryDatabase db;
  late DiaryProvider provider;

  setUp(() async {
    db = InMemoryDatabase();
    provider = DiaryProvider(repository: db, autoInit: false);
    await provider.init();
  });

  test('supports CRUD and orders entries by descending date', () async {
    await provider.addDiaryEntry(
      DiaryEntry(id: 0, date: '2026-12-01', title: 'Older', moodLevel: 3),
    );
    await provider.addDiaryEntry(
      DiaryEntry(id: 0, date: '2026-12-19', title: 'Newer', moodLevel: 5),
    );

    expect(provider.diaryEntries.map((e) => e.title).toList(), ['Newer', 'Older']);

    final newer = provider.diaryEntries.first;
    final updated = DiaryEntry(
      id: newer.id,
      date: newer.date,
      title: 'Updated',
      moodLevel: 4,
    );
    await provider.updateDiaryEntry(updated);
    expect(provider.diaryEntries.first.title, equals('Updated'));

    await provider.deleteDiaryEntry(newer.id);
    expect(provider.diaryEntries, hasLength(1));
    expect(provider.diaryEntries.single.title, equals('Older'));
  });
}
