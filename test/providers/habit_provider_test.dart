import 'package:dailybit/models/habit.dart';
import 'package:dailybit/providers/habit_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../fakes/in_memory_repositories.dart';

String _fmt(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

void main() {
  late InMemoryDatabase db;
  late HabitProvider provider;

  setUp(() async {
    db = InMemoryDatabase();
    provider = HabitProvider(repository: db, autoInit: false);
    await provider.init();
  });

  test('does not delete user habits titled "Hydrate" or "My first habit"', () async {
    await provider.addHabit(Habit(id: 0, title: 'Hydrate', createdAt: _fmt(DateTime.now())));
    await provider.addHabit(Habit(id: 0, title: 'My first habit', createdAt: _fmt(DateTime.now())));

    await provider.refreshAll();

    expect(provider.habits.map((h) => h.title), containsAll(['Hydrate', 'My first habit']));
  });

  test('negative habit defaults to completed when no log exists', () async {
    await provider.addHabit(Habit(id: 0, title: 'No Soda', goalType: 'negative'));
    final habit = provider.habits.single;

    expect(provider.isHabitCompletedOnSelectedDate(habit.id), isTrue);

    await provider.toggleHabitCompletion(habit.id);
    expect(provider.isHabitCompletedOnSelectedDate(habit.id), isFalse);
  });

  test('toggling completion preserves existing progress', () async {
    await provider.addHabit(Habit(id: 0, title: 'Read', goalType: 'repeat', goalValue: 5));
    final habit = provider.habits.single;

    await provider.updateHabitProgress(habit.id, 3, false);
    await provider.toggleHabitCompletion(habit.id);

    expect(provider.isHabitCompletedOnSelectedDate(habit.id), isTrue);
    expect(provider.getHabitProgressOnSelectedDate(habit.id), equals(3));
  });

  test('deleting a habit cascades to its logs', () async {
    await provider.addHabit(Habit(id: 0, title: 'Walk'));
    final habit = provider.habits.single;

    await provider.toggleHabitCompletion(habit.id);
    expect(db.rawLogs, hasLength(1));

    await provider.deleteHabit(habit.id);
    expect(provider.habits, isEmpty);
    expect(db.rawLogs, isEmpty);
    expect(provider.totalHabitsFinished, equals(0));
  });

  test('calculates currentStreak from today and yesterday, resets after gap', () async {
    await provider.addHabit(Habit(id: 0, title: 'Code'));
    final habit = provider.habits.single;
    final today = DateTime.now();

    // Yesterday + 2 days ago -> streak = 2 (inactive today)
    await db.logHabitCompletion(habit.id, _fmt(today.subtract(const Duration(days: 1))), true);
    await db.logHabitCompletion(habit.id, _fmt(today.subtract(const Duration(days: 2))), true);
    await provider.refreshAll();
    expect(provider.currentStreak, equals(2));
    expect(provider.isStreakActiveToday, isFalse);

    // Complete today -> streak = 3 (active today)
    await db.logHabitCompletion(habit.id, _fmt(today), true);
    await provider.refreshAll();
    expect(provider.currentStreak, equals(3));
    expect(provider.isStreakActiveToday, isTrue);

    // Gap (only 3 days ago) -> streak = 0
    await db.deleteAllHabits();
    await provider.addHabit(Habit(id: 0, title: 'Code'));
    await db.logHabitCompletion(provider.habits.single.id, _fmt(today.subtract(const Duration(days: 3))), true);
    await provider.refreshAll();
    expect(provider.currentStreak, equals(0));
  });

  test('handles malformed dates safely in completionRate and getCompletedDaysInMonth', () async {
    await provider.addHabit(Habit(id: 0, title: 'Journal', createdAt: 'not-a-date'));
    final habit = provider.habits.single;
    await db.logHabitCompletion(habit.id, 'bad-date', true);
    await provider.refreshAll();

    expect(() => provider.completionRate, returnsNormally);
    expect(provider.completionRate, equals(0.0));
    expect(provider.getCompletedDaysInMonth(2026, 12), isEmpty);
  });

  test('counts completed morning habits accurately', () async {
    await provider.addHabit(Habit(id: 0, title: 'Stretch', timeOfDay: 'Morning'));
    await provider.addHabit(Habit(id: 0, title: 'Sleep early', timeOfDay: 'Evening'));
    final morning = provider.habits.first;
    final evening = provider.habits.last;

    await db.logHabitCompletion(morning.id, '2026-12-19', true);
    await db.logHabitCompletion(morning.id, '2026-12-20', true);
    await db.logHabitCompletion(evening.id, '2026-12-20', true);
    await provider.refreshAll();

    expect(provider.completedMorningHabitsCount, equals(2));
  });

  test('filters habits by scheduleDaysMask and excludes archived habits', () async {
    // Monday only (bit 0 = 1)
    await provider.addHabit(
      Habit(
        id: 0,
        title: 'Monday Gym',
        scheduleDaysMask: 1 << (DateTime.monday - 1),
        createdAt: '2026-12-01',
      ),
    );
    final monday = DateTime(2026, 12, 14); // Monday
    final tuesday = DateTime(2026, 12, 15); // Tuesday

    expect(provider.habitsForDate(monday).map((h) => h.title), ['Monday Gym']);
    expect(provider.habitsForDate(tuesday), isEmpty);

    // Archiving removes from activeHabits & habitsForDate without deleting logs
    await provider.toggleArchiveHabit(provider.habits.single);
    expect(provider.activeHabits, isEmpty);
    expect(provider.archivedHabits, hasLength(1));
    expect(provider.habitsForDate(monday), isEmpty);
  });

  test('keeps only one habit pinned as Current Focus', () async {
    await provider.addHabit(Habit(id: 0, title: 'First', isCurrentFocus: true));
    await provider.addHabit(Habit(id: 0, title: 'Second', isCurrentFocus: true));

    final focused = provider.habits.where((h) => h.isCurrentFocus).toList();
    expect(focused, hasLength(1));
    expect(focused.single.title, equals('Second'));
  });
}
