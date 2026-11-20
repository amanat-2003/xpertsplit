import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../models/app_user.dart';

/// Thrown when sign-up gives no session: "Confirm email" is on, so the user
/// must enter the emailed code before they are signed in. An expected outcome,
/// not a failure.
class EmailConfirmationRequiredException implements Exception {
  const EmailConfirmationRequiredException();
}

/// The only class that talks to Supabase Auth and the `people` table.
class AuthRepository {
  SupabaseClient get _client => Supabase.instance.client;

  AppUser? get currentUser {
    final user = _client.auth.currentUser;
    return user == null ? null : AppUser.fromSupabase(user);
  }

  /// Emits the user on every auth event (sign in, sign out, refresh...).
  Stream<AppUser?> get userChanges =>
      _client.auth.onAuthStateChange.map((state) {
        appLogger.logBlue(
          'Auth event: ${state.event.name}, '
          'user = ${state.session?.user.email ?? 'none'}',
        );
        final user = state.session?.user;
        return user == null ? null : AppUser.fromSupabase(user);
      });

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    appLogger.logBlue('AuthRepository: signUp($email, name=$name)');
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );
    // With "Confirm email" on, Supabase hides that an email is already
    // registered: it returns a fake user with no identities and sends no code.
    final identities = response.user?.identities;
    if (identities != null && identities.isEmpty) {
      appLogger.logYellow('AuthRepository: signUp email already registered');
      throw const AuthException(
        'User already registered',
        code: 'user_already_exists',
      );
    }
    if (response.session == null) {
      appLogger.logYellow('AuthRepository: signUp OK, code emailed (no session)');
      throw const EmailConfirmationRequiredException();
    }
    appLogger.logGreen('AuthRepository: signUp OK');
  }

  /// Checks the emailed sign-up code. On success this signs the user in.
  Future<void> verifySignUpCode({
    required String email,
    required String code,
  }) async {
    appLogger.logBlue('AuthRepository: verifySignUpCode($email, code=***)');
    await _client.auth.verifyOTP(
      type: OtpType.signup,
      email: email,
      token: code,
    );
    appLogger.logGreen('AuthRepository: sign-up code verified');
  }

  /// Emails a fresh sign-up code.
  Future<void> resendSignUpCode(String email) async {
    appLogger.logBlue('AuthRepository: resendSignUpCode($email)');
    await _client.auth.resend(type: OtpType.signup, email: email);
    appLogger.logGreen('AuthRepository: sign-up code re-sent');
  }

  Future<void> signIn({required String email, required String password}) async {
    appLogger.logBlue('AuthRepository: signIn($email)');
    await _client.auth.signInWithPassword(email: email, password: password);
    appLogger.logGreen('AuthRepository: signIn OK');
  }

  Future<void> signOut() async {
    appLogger.logBlue('AuthRepository: signOut');
    await _client.auth.signOut();
    appLogger.logGreen('AuthRepository: signOut OK');
  }

  Future<void> sendResetCode(String email) async {
    appLogger.logBlue('AuthRepository: sendResetCode($email)');
    await _client.auth.resetPasswordForEmail(email);
    appLogger.logGreen('AuthRepository: reset code requested');
  }

  /// Checks the emailed code. This also signs the user in.
  Future<void> verifyResetCode({
    required String email,
    required String code,
  }) async {
    appLogger.logBlue('AuthRepository: verifyResetCode($email, code=***)');
    await _client.auth.verifyOTP(
      type: OtpType.recovery,
      email: email,
      token: code,
    );
    appLogger.logGreen('AuthRepository: reset code verified');
  }

  Future<void> updatePassword(String newPassword) async {
    appLogger.logBlue('AuthRepository: updatePassword');
    await _client.auth.updateUser(UserAttributes(password: newPassword));
    appLogger.logGreen('AuthRepository: password updated');
  }

  /// Makes sure the user has their own "Me" row in `people`.
  /// Safe to run on every login: it does nothing if the row exists.
  Future<void> ensureSelfPerson() async {
    final user = currentUser;
    if (user == null) return;

    appLogger.logBlue('AuthRepository: ensureSelfPerson check');
    final existing = await _client
        .from('people')
        .select('id')
        .eq('is_self', true)
        .maybeSingle();
    if (existing != null) {
      appLogger.logYellow('AuthRepository: self person already exists');
      return;
    }

    try {
      await _client.from('people').insert({'name': user.name, 'is_self': true});
      appLogger.logGreen('AuthRepository: self person created (${user.name})');
    } on PostgrestException catch (e) {
      // 23505 = unique violation: another device created it first.
      if (e.code == '23505') {
        appLogger.logYellow('AuthRepository: self person created elsewhere');
        return;
      }
      rethrow;
    }
  }
}
