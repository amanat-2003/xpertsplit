import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/views/auth_screen.dart';
import '../../features/auth/views/reset_password_screen.dart';
import '../../features/auth/views/verify_email_screen.dart';
import '../../features/activity/views/activity_screen.dart';
import '../../features/expense_detail/models/expense_detail_args.dart';
import '../../features/expense_detail/views/expense_detail_screen.dart';
import '../../features/expenses/models/expense.dart';
import '../../features/expenses/views/expense_form_screen.dart';
import '../../features/home/views/home_screen.dart';
import '../../features/home/views/home_shell.dart';
import '../../features/people/views/people_screen.dart';
import '../../features/person_detail/models/person_ref.dart';
import '../../features/person_detail/views/person_detail_screen.dart';
import '../../features/settings/views/settings_screen.dart';
import '../../features/settle_up/models/settle_request.dart';
import '../../features/settle_up/views/settle_up_screen.dart';
import '../utils/app_logger.dart';

class AppRoutes {
  const AppRoutes._();

  static const String auth = '/auth';
  static const String resetPassword = '/reset-password';
  static const String verifyEmail = '/verify-email';
  static const String home = '/home';
  static const String activity = '/activity';
  static const String people = '/people';
  static const String expense = '/expense';
  static const String expenseDetail = '/expense/detail';
  static const String settings = '/settings';
  static const String person = '/person';
  static const String settle = '/settle';
}

/// Auth guard. Returns the path to redirect to, or null to stay.
String? _authRedirect(AuthProvider auth, String location) {
  // The reset code signs the user in before the new password is saved. The
  // reset screen is reached with context.push(), so go_router's top-level
  // `location` here still reports the underlying /auth route, not
  // /reset-password — matching on location would never catch this case.
  // Block every redirect during the reset instead, regardless of location.
  if (auth.isResettingPassword) return null;

  final onAuthRoute =
      location == AppRoutes.auth ||
      location == AppRoutes.resetPassword ||
      location == AppRoutes.verifyEmail;

  if (!auth.isSignedIn) return onAuthRoute ? null : AppRoutes.auth;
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
      // `extra` is the email the sign-up code was sent to.
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) =>
            VerifyEmailScreen(email: state.extra! as String),
      ),
      // Full screen (no bottom nav). `extra` is the Expense to edit, or null.
      GoRoute(
        path: AppRoutes.expense,
        builder: (context, state) =>
            ExpenseFormScreen(expense: state.extra as Expense?),
      ),
      // Full screen (no bottom nav). `extra` is always an ExpenseDetailArgs.
      GoRoute(
        path: AppRoutes.expenseDetail,
        builder: (context, state) =>
            ExpenseDetailScreen(args: state.extra! as ExpenseDetailArgs),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      // Full screen (no bottom nav). `extra` is always a PersonRef -- every
      // caller (Home, People) passes one; see PersonDetailScreen's doc.
      GoRoute(
        path: AppRoutes.person,
        builder: (context, state) =>
            PersonDetailScreen(friend: state.extra! as PersonRef),
      ),
      // Full screen (no bottom nav). `extra` is always a SettleRequest, built
      // by Person detail. Pops with true after a successful save.
      GoRoute(
        path: AppRoutes.settle,
        builder: (context, state) =>
            SettleUpScreen(request: state.extra! as SettleRequest),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.activity,
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.people,
                builder: (context, state) => const PeopleScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
