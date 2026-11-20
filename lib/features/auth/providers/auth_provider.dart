import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../utils/auth_error_messages.dart';

/// What the auth screen should do after a sign-up or sign-in attempt.
enum AuthStep { done, needsVerification, failed }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _user = _repository.currentUser;
    appLogger.logBlue('AuthProvider: start, user = ${_user?.email ?? 'none'}');
    if (_user != null) _ensureSelfPerson(_user!.id);
    _subscription = _repository.userChanges.listen(_onUserChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _isLoading = false;
  bool _isResettingPassword = false;
  bool _resetCodeVerified = false;
  String? _selfEnsuredForUserId;

  AppUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isLoading => _isLoading;
  bool get isResettingPassword => _isResettingPassword;

  void _onUserChanged(AppUser? user) {
    _user = user;
    notifyListeners();
    if (user == null) {
      _selfEnsuredForUserId = null;
    } else {
      _ensureSelfPerson(user.id);
    }
  }

  /// Runs once per signed-in user; if it fails it is retried on the next event.
  Future<void> _ensureSelfPerson(String userId) async {
    if (_selfEnsuredForUserId == userId) return;
    _selfEnsuredForUserId = userId;
    try {
      await _repository.ensureSelfPerson();
    } catch (e) {
      _selfEnsuredForUserId = null;
      appLogger.logRed('AuthProvider: ensureSelfPerson failed: $e');
      AppMessenger.showError(authErrorMessage(e));
    }
  }

  /// Wraps an action with loading state, logging and a friendly error Snackbar.
  Future<bool> _run(String label, Future<void> Function() action) async {
    _isLoading = true;
    notifyListeners();
    appLogger.logBlue('AuthProvider: $label started');
    try {
      await action();
      appLogger.logGreen('AuthProvider: $label succeeded');
      return true;
    } catch (e) {
      appLogger.logRed('AuthProvider: $label failed: ${e.runtimeType}: $e');
      AppMessenger.showError(authErrorMessage(e));
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// [AuthStep.needsVerification]: a code was emailed, show the verify screen.
  Future<AuthStep> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    var step = AuthStep.done;
    final ok = await _run('sign up', () async {
      try {
        await _repository.signUp(name: name, email: email, password: password);
      } on EmailConfirmationRequiredException {
        step = AuthStep.needsVerification;
      }
    });
    return ok ? step : AuthStep.failed;
  }

  /// An unverified account signing in gets a fresh code and the verify screen
  /// instead of an error.
  Future<AuthStep> signIn({
    required String email,
    required String password,
  }) async {
    var step = AuthStep.done;
    final ok = await _run('sign in', () async {
      try {
        await _repository.signIn(email: email, password: password);
      } on AuthException catch (e) {
        if (e.code != 'email_not_confirmed') rethrow;
        appLogger.logYellow('AuthProvider: email not confirmed, re-sending code');
        await _repository.resendSignUpCode(email);
        step = AuthStep.needsVerification;
      }
    });
    return ok ? step : AuthStep.failed;
  }

  /// On success the code signs the user in and the router moves to Home.
  Future<bool> verifySignUp({required String email, required String code}) =>
      _run(
        'verify email',
        () => _repository.verifySignUpCode(email: email, code: code),
      );

  Future<bool> resendSignUpCode(String email) =>
      _run('resend sign-up code', () => _repository.resendSignUpCode(email));

  Future<bool> signOut() => _run('sign out', _repository.signOut);

  /// Returns null on success (local session cleared, router returns to sign-in)
  /// or the error message. Shown inside the sheet, not as a Snackbar, because
  /// a Snackbar would sit behind the sheet and keyboard.
  Future<String?> deleteAccount(String password) async {
    _isLoading = true;
    notifyListeners();
    appLogger.logBlue('AuthProvider: delete account started');
    try {
      await _repository.deleteAccount(password);
      appLogger.logGreen('AuthProvider: delete account succeeded');
      return null;
    } catch (e) {
      appLogger.logRed('AuthProvider: delete account failed: ${e.runtimeType}: $e');
      return authErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendResetCode(String email) {
    _resetCodeVerified = false;
    return _run('send reset code', () => _repository.sendResetCode(email));
  }

  /// Verifies the code (once) and saves the new password.
  Future<bool> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    // Set before verifying: the code signs the user in, and the router must
    // not jump to Home before the new password is saved.
    _isResettingPassword = true;
    final ok = await _run('reset password', () async {
      if (!_resetCodeVerified) {
        await _repository.verifyResetCode(email: email, code: code);
        _resetCodeVerified = true;
      }
      await _repository.updatePassword(newPassword);
    });
    if (ok || !_resetCodeVerified) {
      _resetCodeVerified = false;
      _isResettingPassword = false;
      notifyListeners();
    }
    return ok;
  }

  /// Called when the reset screen closes.
  void endPasswordReset() {
    if (!_isResettingPassword && !_resetCodeVerified) return;
    _isResettingPassword = false;
    _resetCodeVerified = false;
    // Dispose runs mid-frame, so notify after it.
    scheduleMicrotask(notifyListeners);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
