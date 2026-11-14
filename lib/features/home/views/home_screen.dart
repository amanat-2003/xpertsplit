import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';

/// Placeholder, used to test sign-in and sign-out. Replaced by the real Home later.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Selector<AuthProvider, AppUser?>(
              selector: (_, auth) => auth.user,
              builder: (context, user, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Hi, ${user?.name ?? ''}',
                      textAlign: TextAlign.center,
                      style: textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      user?.email ?? '',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 32),
                    OutlinedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.read<AuthProvider>().signOut();
                      },
                      child: const Text('Log out'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
