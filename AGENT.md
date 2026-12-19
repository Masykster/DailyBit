# Project Instructions

DailyBit is a 100% **offline-first** Flutter habit tracker and daily mood diary with a Duolingo-inspired UI, local Isar Plus persistence, daily reminders, and validated JSON Export/Import backup. No login, Firebase, or cloud sync is used.

## Tech Stack
- **Framework / SDK**: Flutter (`3.41.4`), Dart (`^3.11.1`)
- **State Management**: `provider` (`ProfileStore`, `HabitProvider`, `DiaryProvider`, `BackupService` via `MultiProvider` in `lib/main.dart`)
- **Local Persistence**: `isar_plus` (native Isar on mobile/desktop; in-memory SQLite on web) + `shared_preferences` (onboarding flag, display name, reminder toggle, one-time migration) + local compressed avatar JPEG file via conditional `AvatarFileStore`
- **Backup & Media**: `file_picker` (`^13.0.0`, SAF JSON export/import) + `image_picker` (512x512 JPEG profile avatar)
- **UI & Feedback**: `flex_color_scheme`, `chiclet`, `google_fonts` (Fredoka headings, Nunito body), `flutter_animate`, `persistent_bottom_nav_bar`, `cherry_toast`
- **Notifications**: `flutter_local_notifications` + `timezone` (mobile only; no-op on web)

## Code Style
- File names: `snake_case.dart`; classes/widgets: `PascalCase`; methods/fields: `camelCase`; private members prefixed with `_`.
- Strict static analysis in `analysis_options.yaml`: `strict-casts`, `strict-inference`, `strict-raw-types`.
- Enforced lint rules: `prefer_const_constructors`, `prefer_const_declarations`, `prefer_final_locals`, `avoid_print`, `unawaited_futures`, `always_declare_return_types`, `prefer_single_quotes`.
- Use `debugPrint` (never `print`) for diagnostics and `unawaited(...)` for intentional fire-and-forget futures.
- Use `AppToast` (`lib/utils/app_toast.dart`) instead of `SnackBar` for user feedback.
- Regenerate `*.g.dart` whenever modifying `@collection` models (`lib/models/*.dart`); never hand-edit generated files.

## Testing
- Run tests: `flutter test`
- Test pattern: `test/**/*_test.dart`
- Uses in-memory repository adapters (`test/fakes/in_memory_repositories.dart`) injected via `HabitRepository`, `DiaryRepository`, and `BackupDataStore` seams.

## Build & Run
- Install deps: `flutter pub get`
- Codegen (after editing Isar models): `dart run build_runner build --delete-conflicting-outputs`
- Analyze / lint: `flutter analyze`
- Dev run: `flutter run`
- Build Android APK: `flutter build apk --release`
- Regenerate native splash: `dart run flutter_native_splash:create`
- **CI/CD**: `.github/workflows/ci.yml` runs `flutter analyze`, `flutter test`, and builds a zero-secret universal `app-release.apk` artifact on every push to `main` (and publishes a GitHub Release on `v*` tags).

## Project Structure
- `lib/domain/` — Port interfaces (`HabitRepository`, `DiaryRepository`, `BackupDataStore`)
- `lib/models/` — Isar `@collection` schemas (`Habit`, `HabitLog`, `DiaryEntry`) and generated `*.g.dart`
- `lib/providers/` — `ChangeNotifier` state (`HabitProvider`, `DiaryProvider`) injected with repositories
- `lib/services/` — `DatabaseHelper` (indexed Isar adapter), `ProfileStore` + conditional `avatar_file_store_*.dart`, `BackupService` (validated JSON export/import), `NotificationService`
- `lib/screens/` — `splash_screen`, `onboarding_screen`, and `home_page` bottom-nav shell
- `lib/screens/views/` — `home_view`, `diary_view`, `history_view`, `me_view`, `habit_create_screen`, `habit_type_selector_sheet`
- `lib/widgets/` — `chiclet_habit_card`, `home_widgets`, `diary_widgets`
- `lib/utils/` — `app_toast.dart`

## Conventions
- **Data flow**: UI invokes Provider methods -> repository persists to Isar using indexed queries -> Provider reloads and calls `notifyListeners()`.
- **Lifecycle safety**: Own and dispose `TextEditingController`, `PersistentTabController`, and `FixedExtentScrollController` inside `StatefulWidget` state; never call `notifyListeners()` inside `dispose()`; guard post-`await` `setState`/`context` with `mounted`.
- **Backup safety**: Reject JSON backups >10 MB or invalid schema versions before replacing data; restore runs inside a single atomic Isar transaction.
- **Default profile**: `ProfileStore.defaultDisplayName` is `'Guest'` (editable locally).
