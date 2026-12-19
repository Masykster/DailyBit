# DailyBit

**Sedikit setiap hari, besar hasilnya.**

A lightweight, 100% **offline-first** habit tracker & daily mood diary built with Flutter and SQLite (`sqflite`). No account, no login, and no cloud required — all data stays on your device with optional validated JSON Export/Import backup.

## Features

- **Habit Tracking**: Regular, Negative, and One-Time TODO habits with duration timer, repeat counter, or check-off goals, curated icon picker, color palettes, **Current Focus** hero pinning, **Mon–Sun custom weekday scheduling**, **Archive/Restore**, haptic feedback, and 1-tap starter templates.
- **Daily Progress & Streaks**: Animated daily completion banner, per-habit streak pills (`🔥 7d`), Current Streak, and Best Streak tracking.
- **Insights & Consistency**: GitHub-style **12-week Consistency Heatmap**, 7-day completion bar chart, **Habit × Mood Correlation**, Cupertino calendar browser, and **8 dynamic achievements**.
- **Full-Screen Daily Diary**: Distraction-free editor with date picker, guided journal prompts, live word count, keyword search, day/mood filters, and a **14-day Mood Trend Sparkline**.
- **Profile, Gamification & Themes**: Editable local profile (`Guest` default), compressed local avatar photo, **XP & Level progression**, **Light / Dark / System** mode, customizable daily reminder time, and **Backup & Restore (JSON)**.

## Tech Stack

| Category | Technology |
|---|---|
| Framework | Flutter (`3.41.4`) / Dart (`^3.11.1`) |
| State | `provider` (`ChangeNotifier`) |
| Local DB | `sqflite` (Android/iOS native SQLite with indexed tables & cascade deletes) |
| Backup & Media | `file_picker` (`^13.0.0`), `image_picker` |
| UI & Fonts | `flex_color_scheme` (Light + Dark), `chiclet`, `google_fonts` (Fredoka & Nunito), `flutter_animate` |
| Notifications | `flutter_local_notifications` + `timezone` (`latest_10y`) |
| CI/CD | GitHub Actions (zero-secret analyze, test, R8-shrunk split-ABI APK build) |

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Download APK from GitHub Actions

1. Push to `main` (or run **Actions → CI / Build Android APK → Run workflow**).
2. Download **`DailyBit-APK-arm64-v8a`** (recommended for modern 64-bit Android phones) or **`DailyBit-APK-armeabi-v7a`** (older 32-bit phones).
3. Push a version tag (e.g. `git tag v1.1.0 && git push --tags`) to automatically publish a GitHub Release with both APKs attached.

## License

For educational and personal use.
