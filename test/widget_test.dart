import 'package:dailybit/providers/diary_provider.dart';
import 'package:dailybit/providers/habit_provider.dart';
import 'package:dailybit/screens/home_page.dart';
import 'package:dailybit/screens/views/me_view.dart';
import 'package:dailybit/services/backup_service.dart';
import 'package:dailybit/services/profile_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/in_memory_repositories.dart';

Future<Widget> _buildTestApp(Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final db = InMemoryDatabase();
  final profileStore = ProfileStore();
  await profileStore.init('');
  final backupService = BackupService(
    habitRepository: db,
    diaryRepository: db,
    dataStore: db,
    profileStore: profileStore,
  );
  final habitProvider = HabitProvider(repository: db, autoInit: false);
  final diaryProvider = DiaryProvider(repository: db, autoInit: false);
  await habitProvider.init();
  await diaryProvider.init();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfileStore>.value(value: profileStore),
      Provider<BackupService>.value(value: backupService),
      ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
      ChangeNotifierProvider<DiaryProvider>.value(value: diaryProvider),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('MeView renders offline profile with Guest default and JSON backup option', (WidgetTester tester) async {
    final app = await _buildTestApp(const Scaffold(body: MeView()));
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Backup & Restore (JSON)'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Reminder Time'), findsOneWidget);
    expect(find.text('LVL 1'), findsOneWidget);
    expect(find.text('LOGIN'), findsNothing);
    expect(find.text('LOGOUT'), findsNothing);
    expect(find.text('Sync to Cloud Store'), findsNothing);
  });

  testWidgets('HomePage applies top SafeArea and renders starter templates when empty', (WidgetTester tester) async {
    const statusBarHeight = 36.0;
    final innerApp = await _buildTestApp(const HomePage());

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(412, 915),
          padding: EdgeInsets.only(top: statusBarHeight, bottom: 16),
          viewPadding: EdgeInsets.only(top: statusBarHeight, bottom: 16),
        ),
        child: innerApp,
      ),
    );
    await tester.pumpAndSettle();

    final todayRect = tester.getTopLeft(find.text('TODAY'));
    expect(todayRect.dy, greaterThanOrEqualTo(statusBarHeight));
    expect(find.text('Start with a quick habit'), findsOneWidget);
  });
}
