import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/providers/theme_mode_provider.dart';
import 'core/utils/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Env.isConfigured) {
    appLogger.logRed(
      'Supabase keys missing. Run with --dart-define-from-file=env.json '
      '(see docs/SETUP_STEPS.md).',
    );
    throw StateError('SUPABASE_URL / SUPABASE_ANON_KEY not set');
  }

  appLogger.logBlue('Main: initialising Supabase');
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
  appLogger.logGreen(
    'Main: Supabase ready, existing session = '
    '${Supabase.instance.client.auth.currentSession != null}',
  );

  final themeModeProvider = await ThemeModeProvider.load();

  runApp(XpertSplitApp(themeModeProvider: themeModeProvider));
}
