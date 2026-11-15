import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/providers/theme_mode_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_messenger.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/balances/providers/balances_provider.dart';
import 'features/balances/repositories/balances_repository.dart';
import 'features/expenses/providers/expenses_provider.dart';
import 'features/expenses/repositories/expenses_repository.dart';
import 'features/people/providers/people_provider.dart';
import 'features/people/repositories/people_repository.dart';
import 'features/settle_up/providers/settle_up_provider.dart';
import 'features/settle_up/repositories/settle_up_repository.dart';

class XpertSplitApp extends StatefulWidget {
  const XpertSplitApp({super.key, required this.themeModeProvider});

  /// Loaded in main() so the saved theme is applied from the first frame.
  final ThemeModeProvider themeModeProvider;

  @override
  State<XpertSplitApp> createState() => _XpertSplitAppState();
}

class _XpertSplitAppState extends State<XpertSplitApp> {
  // Created once so the router is not rebuilt on every build().
  late final AuthProvider _auth = AuthProvider(AuthRepository());
  late final GoRouter _router = createRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    widget.themeModeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider<ThemeModeProvider>.value(
          value: widget.themeModeProvider,
        ),
        // Loads the people list on sign-in and clears it on sign-out.
        ChangeNotifierProxyProvider<AuthProvider, PeopleProvider>(
          create: (_) => PeopleProvider(PeopleRepository()),
          update: (_, auth, people) => people!..onUserChanged(auth.user?.id),
        ),
        // Same for the expense list shown in the Activity tab.
        ChangeNotifierProxyProvider<AuthProvider, ExpensesProvider>(
          create: (_) => ExpensesProvider(ExpensesRepository()),
          update: (_, auth, expenses) =>
              expenses!..onUserChanged(auth.user?.id),
        ),
        // Settlements: saves/deletes them, feeds the Activity tab, and its
        // revision tells Home to reload.
        ChangeNotifierProxyProvider<AuthProvider, SettleUpProvider>(
          create: (_) => SettleUpProvider(SettleUpRepository()),
          update: (_, auth, settlements) =>
              settlements!..onUserChanged(auth.user?.id),
        ),
        // Home balances: loads on sign-in, reloads after an expense or a
        // settlement changes.
        ChangeNotifierProxyProvider3<
          AuthProvider,
          ExpensesProvider,
          SettleUpProvider,
          BalancesProvider
        >(
          create: (_) => BalancesProvider(BalancesRepository()),
          update: (_, auth, expenses, settlements, balances) => balances!
            ..onUserChanged(auth.user?.id)
            ..onExpensesRevision(expenses.revision)
            ..onSettlementsRevision(settlements.revision),
        ),
      ],
      // Only the MaterialApp rebuilds when the theme choice changes.
      child: Selector<ThemeModeProvider, ThemeMode>(
        selector: (_, theme) => theme.mode,
        builder: (context, mode, _) => MaterialApp.router(
          title: 'XpertSplit',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          scaffoldMessengerKey: AppMessenger.key,
          routerConfig: _router,
          // Status bar and nav bar icons follow the active theme.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.overlayStyleFor(Theme.of(context).brightness),
            child: child!,
          ),
        ),
      ),
    );
  }
}
