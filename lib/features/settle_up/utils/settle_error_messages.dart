import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns a settlement save/delete error into a short, user-safe message.
String settleErrorMessage(Object error) {
  if (error is SocketException || error is AuthRetryableFetchException) {
    return 'No internet connection';
  }
  return 'Something went wrong. Please try again';
}
