import 'package:dailybit/providers/diary_provider.dart';
import 'package:dailybit/providers/habit_provider.dart';
import 'package:dailybit/screens/views/me_view.dart';
import 'package:dailybit/services/backup_service.dart';
import 'package:dailybit/services/profile_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/in_memory_repositories.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('MeView renders offline profile with Guest default and JSON backup option', (WidgetTester tester) async {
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

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProfileStore>.value(value: profileStore),
          Provider<BackupService>.value(value: backupService),
          ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
          ChangeNotifierProvider<DiaryProvider>.value(value: diaryProvider),
        ],
        child: const MaterialApp(
          home: Scaffold(body: MeView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Backup & Restore (JSON)'), findsOneWidget);
    expect(find.text('LOGIN'), findsNothing);
    expect(find.text('LOGOUT'), findsNothing);
    expect(find.text('Sync to Cloud Store'), findsNothing);
  });
}
