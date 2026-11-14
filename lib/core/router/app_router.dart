import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/views/auth_screen.dart';
import '../../features/auth/views/reset_password_screen.dart';
import '../../features/home/views/home_screen.dart';
import '../utils/app_logger.dart';

class AppRoutes {
  const AppRoutes._();

  static const String auth = '/auth';
  static const String resetPassword = '/reset-password';
  static const String home = '/home';
}

/// Auth guard. Returns the path to redirect to, or null to stay.
String? _authRedirect(AuthProvider auth, String location) {
  final onAuthRoute =
      location == AppRoutes.auth || location == AppRoutes.resetPassword;

  if (!auth.isSignedIn) return onAuthRoute ? null : AppRoutes.auth;

  // The reset code signs the user in before the new password is saved,
  // so keep them on the reset screen until that finishes.
  if (auth.isResettingPassword && location == AppRoutes.resetPassword) {
    return null;
  }
  return onAuthRoute ? AppRoutes.home : null;
}

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: auth,
    redirect: (context, state) {
      final target = _authRedirect(auth, state.matchedLocation);
      if (target != null) {
        appLogger.logOrange(
          'Router: ${state.matchedLocation} -> $target '
          '(signedIn=${auth.isSignedIn}, resetting=${auth.isResettingPassword})',
        );
      }
      return target;
    },
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) =>
            ResetPasswordScreen(initialEmail: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
}
