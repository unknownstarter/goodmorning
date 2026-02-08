import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/preferences_provider.dart';
import '../../features/alarm/screens/home_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/call/screens/active_call_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingComplete = ref.read(onboardingCompleteProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final path = state.uri.path;
      if (!onboardingComplete && path != '/onboarding') {
        return '/onboarding';
      }
      if (onboardingComplete && path == '/onboarding') {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/active-call',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const ActiveCallScreen(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
                child: child,
              ),
            );
          },
        ),
      ),
    ],
  );
});
