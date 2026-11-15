import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_messenger.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/people/providers/people_provider.dart';
import 'features/people/repositories/people_repository.dart';

class XpertSplitApp extends StatefulWidget {
  const XpertSplitApp({super.key});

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        // Loads the people list on sign-in and clears it on sign-out.
        ChangeNotifierProxyProvider<AuthProvider, PeopleProvider>(
          create: (_) => PeopleProvider(PeopleRepository()),
          update: (_, auth, people) => people!..onUserChanged(auth.user?.id),
        ),
      ],
      child: MaterialApp.router(
        title: 'XpertSplit',
        theme: AppTheme.light(),
        scaffoldMessengerKey: AppMessenger.key,
        routerConfig: _router,
      ),
    );
  }
}
