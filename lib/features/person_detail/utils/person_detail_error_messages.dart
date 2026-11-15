import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns a Person-detail-loading error into a short, user-safe message.
String personDetailErrorMessage(Object error) {
  if (error is SocketException) return 'No internet connection';
  if (error is AuthRetryableFetchException) {
    // statusCode is null when the device is offline, set when Supabase failed.
    return error.statusCode == null
        ? 'No internet connection'
        : 'Server error (status ${error.statusCode}). Please try again';
  }
  return 'Something went wrong. Please try again';
}
