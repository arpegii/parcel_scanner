import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:parcel_scanner/router/app_router.dart';
import 'package:parcel_scanner/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  // Check if session has expired on every startup
  final prefs = await SharedPreferences.getInstance();
  final pausedAt = prefs.getInt('paused_at');

  if (pausedAt != null) {
    final secondsAway =
        DateTime.now().millisecondsSinceEpoch ~/ 1000 - pausedAt;
    if (secondsAway >= 60) {
      await Supabase.instance.client.auth.signOut();
    }
  } else {
    // No timestamp = cold start, always sign out
    await Supabase.instance.client.auth.signOut();
  }

  await prefs.remove('paused_at'); // clear after checking

  runApp(const ParcelScannerApp());
}

class ParcelScannerApp extends StatefulWidget {
  const ParcelScannerApp({super.key});

  @override
  State<ParcelScannerApp> createState() => _ParcelScannerAppState();
}

class _ParcelScannerAppState extends State<ParcelScannerApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final prefs = await SharedPreferences.getInstance();

    if (state == AppLifecycleState.paused) {
      // Save timestamp to SharedPreferences so it survives process death
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await prefs.setInt('paused_at', now);
    }

    if (state == AppLifecycleState.resumed) {
      final pausedAt = prefs.getInt('paused_at');
      if (pausedAt != null) {
        final secondsAway =
            DateTime.now().millisecondsSinceEpoch ~/ 1000 - pausedAt;
        if (secondsAway >= 60) {
          await prefs.remove('paused_at');
          Supabase.instance.client.auth.signOut(); // router handles redirect
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Parcel Scanner',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      routerConfig: AppRouter.router,
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFE53935),
        brightness: Brightness.dark,
        primary: const Color(0xFFE53935),
        secondary: const Color(0xFFFF7043),
        surface: const Color(0xFF1C1C1E),
        error: const Color(0xFFFF453A),
      ),
      scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE53935),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.spaceGrotesk(
              fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1C1C1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF2C2C2E), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1C1C1E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2C2C2E)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE53935), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
        hintStyle: const TextStyle(color: Color(0xFF8E8E93)),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF1C1C1E),
        contentTextStyle: TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
