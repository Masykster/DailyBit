import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import 'providers/diary_provider.dart';
import 'providers/habit_provider.dart';
import 'screens/splash_screen.dart';
import 'services/backup_service.dart';
import 'services/database_helper.dart';
import 'services/notification_service.dart';
import 'services/profile_store.dart';

// Shared Fredoka headline overrides — applied to both light and dark text themes.
TextTheme _fredokaOverrides(TextTheme base, Color headingColor) {
  return base.copyWith(
    displayLarge: GoogleFonts.fredoka(fontSize: 57, fontWeight: FontWeight.w800, color: headingColor),
    displayMedium: GoogleFonts.fredoka(fontSize: 45, fontWeight: FontWeight.w800, color: headingColor),
    displaySmall: GoogleFonts.fredoka(fontSize: 36, fontWeight: FontWeight.w800, color: headingColor),
    headlineLarge: GoogleFonts.fredoka(fontSize: 32, fontWeight: FontWeight.w800, color: headingColor),
    headlineMedium: GoogleFonts.fredoka(fontSize: 28, fontWeight: FontWeight.w700, color: headingColor),
    headlineSmall: GoogleFonts.fredoka(fontSize: 24, fontWeight: FontWeight.w700, color: headingColor),
    titleLarge: GoogleFonts.fredoka(fontSize: 22, fontWeight: FontWeight.w700, color: headingColor),
    titleMedium: GoogleFonts.fredoka(fontSize: 16, fontWeight: FontWeight.w600, color: headingColor),
    titleSmall: GoogleFonts.fredoka(fontSize: 14, fontWeight: FontWeight.w600, color: headingColor),
  );
}

const SystemUiOverlayStyle _lightOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarContrastEnforced: false,
);

const SystemUiOverlayStyle _darkOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarContrastEnforced: false,
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(_lightOverlayStyle);

  // Initialize local SQLite database & profile store
  String appDir = '';
  if (!kIsWeb) {
    final dir = await getApplicationDocumentsDirectory();
    appDir = dir.path;
  }
  await DatabaseHelper.instance.init();
  await ProfileStore.instance.init(appDir);

  // Initialize local notification service (no-op on web)
  await NotificationService.instance.init();

  // ─── Global Error Handlers ───
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('┌── FlutterError ──');
    debugPrint('│ ${details.exceptionAsString()}');
    debugPrint('└── ${details.stack?.toString().split('\n').take(5).join('\n│ ')}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('┌── PlatformError ──');
    debugPrint('│ $error');
    debugPrint('└── ${stack.toString().split('\n').take(5).join('\n│ ')}');
    return true;
  };

  final db = DatabaseHelper.instance;
  final profileStore = ProfileStore.instance;
  final backupService = BackupService(
    habitRepository: db,
    diaryRepository: db,
    dataStore: db,
    profileStore: profileStore,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileStore>.value(value: profileStore),
        Provider<BackupService>.value(value: backupService),
        ChangeNotifierProvider<HabitProvider>(
          create: (_) => HabitProvider(repository: db),
        ),
        ChangeNotifierProvider<DiaryProvider>(
          create: (_) => DiaryProvider(repository: db),
        ),
      ],
      child: const DailybitApp(),
    ),
  );
}

class DailybitApp extends StatelessWidget {
  const DailybitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<ProfileStore, ThemeMode>((p) => p.themeMode);

    const primary = Color(0xFF58CC02);
    const primaryLight = Color(0xFFDDF4FF);
    const secondary = Color(0xFF1CB0F6);

    final lightTheme = FlexThemeData.light(
      colors: FlexSchemeColor.from(
        primary: primary,
        primaryContainer: primaryLight,
        secondary: secondary,
      ),
      surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
      blendLevel: 0,
      subThemesData: const FlexSubThemesData(
        cardRadius: 16.0,
        defaultRadius: 12.0,
        bottomNavigationBarOpacity: 1.0,
      ),
      useMaterial3: true,
      fontFamily: GoogleFonts.nunito().fontFamily,
    ).copyWith(
      scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      textTheme: _fredokaOverrides(
        GoogleFonts.nunitoTextTheme(ThemeData.light().textTheme),
        const Color(0xFF4B4B4B),
      ),
    );

    final darkTheme = FlexThemeData.dark(
      colors: FlexSchemeColor.from(
        primary: primary,
        primaryContainer: const Color(0xFF1E3A2F),
        secondary: secondary,
      ),
      surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
      blendLevel: 8,
      subThemesData: const FlexSubThemesData(
        cardRadius: 16.0,
        defaultRadius: 12.0,
        bottomNavigationBarOpacity: 1.0,
      ),
      useMaterial3: true,
      fontFamily: GoogleFonts.nunito().fontFamily,
    ).copyWith(
      scaffoldBackgroundColor: const Color(0xFF121619),
      textTheme: _fredokaOverrides(
        GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme),
        const Color(0xFFEAECEF),
      ),
    );

    return MaterialApp(
      title: 'DailyBit',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
      ],
      builder: (ctx, child) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark ? _darkOverlayStyle : _lightOverlayStyle,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}
