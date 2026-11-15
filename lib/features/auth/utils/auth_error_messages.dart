import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/auth_repository.dart';

/// Turns any error into a short message that is safe to show the user.
String authErrorMessage(Object error) {
  if (error is EmailConfirmationRequiredException) {
    return 'Email confirmation is still ON in Supabase. '
        'Turn it off (see docs/SETUP_STEPS.md).';
  }
  if (error is SocketException) {
    return 'No internet connection';
  }
  if (error is AuthRetryableFetchException) {
    // No statusCode means the request never reached Supabase (device offline).
    // A statusCode (e.g. 504) means Supabase's server failed, often while
    // sending email through SMTP, so the device's internet is not the issue.
    return error.statusCode == null
        ? 'No internet connection'
        : 'Server error (status ${error.statusCode}). Please try again';
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Wrong email or password';
      case 'user_already_exists':
      case 'email_exists':
        return 'This email is already registered. Try signing in';
      case 'weak_password':
        return 'Password must be at least 8 characters';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Too many attempts. Try again in a few minutes';
      case 'otp_expired':
        return 'Invalid or expired code';
    }
  }
  return 'Something went wrong. Please try again';
}
