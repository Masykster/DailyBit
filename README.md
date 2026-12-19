# DailyBit

**Sedikit setiap hari, besar hasilnya.**

A 100% **offline-first** habit tracker & daily mood diary built with Flutter, inspired by Duolingo's playful UI. No account, no login, and no cloud required — all data stays on your device with optional local JSON Export/Import backup.

## Features

- **Habit Tracking**: Regular, Negative, and One-Time TODO habits with duration timer, repeat counter, or check-off goals, time-of-day scheduling, and color palettes.
- **Streak System**: Consecutive-day streak tracking across Home, Diary, History, and Profile.
- **Daily Diary**: Journal entries with 5 mood levels (custom SVG emojis) and day/mood filters.
- **History & Achievements**: Cupertino calendar browser, habits grouped by actual time of day, and 4 dynamic achievements (Wildfire, Early Bird, Scholar, Legendary).
- **Local Profile (`Guest` default)**: Editable display name and compressed local avatar photo (no Base64 blobs in `SharedPreferences`).
- **Offline Backup & Restore (JSON)**: Export all habits, logs, diary entries, and display name to a `.json` file and restore atomically with schema validation and a 10 MB safety limit.
- **Daily Reminders**: Local scheduled notifications on Android & iOS.

## Tech Stack

| Category | Technology |
|---|---|
| Framework | Flutter (`3.41.4`) / Dart (`^3.11.1`) |
| State | `provider` (`ChangeNotifier`) |
| Local DB | `isar_plus` (native Isar on mobile/desktop, SQLite in-memory on web) |
| Backup & Media | `file_picker` (`^13.0.0`), `image_picker` |
| UI & Fonts | `flex_color_scheme`, `chiclet`, `google_fonts` (Fredoka & Nunito), `flutter_animate` |
| Notifications | `flutter_local_notifications` + `timezone` |
| CI/CD | GitHub Actions (zero-secret analyze, test, and Android APK build) |

A gamified habit tracker & daily diary app built with Flutter, inspired by Duolingo's bouncy and playful UI. Build better habits, journal your thoughts, and track your personal growth — one day at a time.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

No Firebase setup or secrets are required.

### Download APK from GitHub Actions

1. Push to `main` (or trigger **Actions → CI / Build Android APK → Run workflow**).
2. Download the **`DailyBit-APK`** artifact containing `app-release.apk` and install it directly on Android.
3. Push a version tag (e.g. `git tag v1.0.1 && git push --tags`) to automatically publish a GitHub Release with the APK attached.

*(Optional)* For custom release signing in CI, add `KEYSTORE_JKS_B64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, and `KEY_PASSWORD` in repository secrets; otherwise CI signs with the debug key so the APK installs directly for personal use.

## License

For educational and personal use.
