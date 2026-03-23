import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:parcel_scanner/screens/login_screen.dart';
import 'package:parcel_scanner/screens/rider_select_screen.dart';
import 'package:parcel_scanner/screens/scanner_screen.dart';
import 'package:parcel_scanner/screens/batch_review_screen.dart';
import 'package:parcel_scanner/screens/success_screen.dart';
import 'package:parcel_scanner/models/rider.dart';

class AuthChangeNotifier extends ChangeNotifier {
  late final StreamSubscription<AuthState> _sub;

  AuthChangeNotifier() {
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

class AppRouter {
  static final _authNotifier = AuthChangeNotifier();

  static final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: _authNotifier,
    redirect: (context, state) {
      final isLoggedIn = Supabase.instance.client.auth.currentUser != null;
      final isLoginPage = state.matchedLocation == '/login';
      if (!isLoggedIn && !isLoginPage) return '/login';
      if (isLoggedIn && isLoginPage) return '/riders';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/riders',
        builder: (context, state) => const RiderSelectScreen(),
      ),
      GoRoute(
        path: '/scanner',
        builder: (context, state) {
          final rider = state.extra as Rider;
          return ScannerScreen(rider: rider);
        },
      ),
      GoRoute(
        path: '/review',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return BatchReviewScreen(
            rider: extra['rider'] as Rider,
            scannedIds: extra['scannedIds'] as List<int>,
          );
        },
      ),
      GoRoute(
        path: '/success',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return SuccessScreen(
            rider: extra['rider'] as Rider,
            assignedCount: extra['assignedCount'] as int,
            skippedCount: extra['skippedCount'] as int,
          );
        },
      ),
    ],
  );
}
