# Project Instructions

DailyBit is a 100% **offline-first** Flutter habit tracker and daily mood diary with a Duolingo-inspired UI, native SQLite (`sqflite`) persistence, analytics/heatmap, XP/levels, Light/Dark/System theming, daily reminders, and validated JSON Export/Import backup. No login, Firebase, or cloud sync is used.

## Tech Stack
- **Framework / SDK**: Flutter (`3.41.4`), Dart (`^3.11.1`)
- **State Management**: `provider` (`ProfileStore`, `HabitProvider`, `DiaryProvider`, `BackupService` via `MultiProvider` in `lib/main.dart`)
- **Local Persistence**: `sqflite` (Android/iOS native SQLite with indexed tables & `ON DELETE CASCADE`, in-memory web fallback) + `shared_preferences` (onboarding flag, display name, themeMode, reminder settings) + local compressed avatar JPEG via conditional `AvatarFileStore`
- **Backup & Media**: `file_picker` (`^13.0.0`, SAF JSON export/import) + `image_picker` (512x512 JPEG profile avatar)
- **UI & Feedback**: `flex_color_scheme` (Light + Dark), `chiclet`, `google_fonts` (Fredoka & Nunito), `flutter_animate`, `persistent_bottom_nav_bar`, `cherry_toast`
- **Notifications**: `flutter_local_notifications` + `timezone/data/latest_10y.dart` (mobile only; no-op on web)

## Code Style
- File names: `snake_case.dart`; classes/widgets: `PascalCase`; methods/fields: `camelCase`; private members prefixed with `_`.
- Strict static analysis in `analysis_options.yaml`: `strict-casts`, `strict-inference`, `strict-raw-types`.
- Enforced lint rules: `prefer_const_constructors`, `prefer_const_declarations`, `prefer_final_locals`, `avoid_print`, `unawaited_futures`, `always_declare_return_types`, `prefer_single_quotes`.
- Never construct non-const `IconData(...)` dynamically (breaks `--tree-shake-icons` in release builds); always resolve via `lib/domain/habit_icons.dart`.
- Use `debugPrint` (never `print`), `unawaited(...)` for fire-and-forget futures, and `AppToast` instead of `SnackBar`.

## Testing
- Run tests: `flutter test`
- Test pattern: `test/**/*_test.dart`
- Uses in-memory repository adapters (`test/fakes/in_memory_repositories.dart`) injected via `HabitRepository`, `DiaryRepository`, and `BackupDataStore` seams.

## Build & Run
- Install deps: `flutter pub get`
- Analyze / lint: `flutter analyze`
- Dev run: `flutter run`
- Build optimized split-ABI release APKs: `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info`
- **CI/CD**: `.github/workflows/ci.yml` runs `flutter analyze`, `flutter test`, and builds zero-secret R8-shrunk split-ABI APKs (`DailyBit-APK-arm64-v8a` & `DailyBit-APK-armeabi-v7a`) on push to `main` (and publishes GitHub Releases on `v*` tags).

## Project Structure
- `lib/domain/` — Port interfaces (`repositories.dart`), pure analytics engine (`habit_analytics.dart`), tree-shake-safe icon catalog & templates (`habit_icons.dart`)
- `lib/models/` — Plain Dart models (`Habit` with `scheduleDaysMask` & `isArchived`, `HabitLog`, `DiaryEntry`) with `toMap`/`fromMap` (zero codegen)
- `lib/providers/` — `HabitProvider`, `DiaryProvider` injected with repository seams
- `lib/services/` — `DatabaseHelper` (`sqflite`), `ProfileStore` + conditional `avatar_file_store_*.dart`, `BackupService`, `NotificationService`
- `lib/screens/` — `splash_screen`, `onboarding_screen` (WebP illustrations), `home_page` (`SafeArea` bottom-nav shell)
- `lib/screens/views/` — `home_view`, `diary_view`, `diary_editor_screen`, `history_view`, `me_view`, `habit_create_screen`, `habit_type_selector_sheet`
- `lib/widgets/` — `chiclet_habit_card`, `home_widgets`, `diary_widgets`
- `lib/utils/` — `app_toast.dart`

## Conventions
- **Lifecycle safety**: Own & dispose controllers inside `StatefulWidget` state; never call `notifyListeners()` inside `dispose()`; guard post-`await` UI updates with `mounted`.
- **APK size discipline**: Keep onboarding/raster assets WebP-compressed, R8 + `isShrinkResources` enabled with `android/app/proguard-rules.pro`, and split ABIs in CI.
- **Default profile**: `ProfileStore.defaultDisplayName` is `'Guest'` (editable locally).
