import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns an expense-related error into a short, user-safe message.
String expenseErrorMessage(Object error) {
  if (error is SocketException || error is AuthRetryableFetchException) {
    return 'No internet connection';
  }
  if (error is PostgrestException) {
    // Raised by add/update_transaction when sums do not match the total.
    if (error.message.contains('must equal total') ||
        error.message.contains('must both equal total')) {
      return "The amounts don't add up to the total";
    }
    if (error.message.contains('Transaction not found')) {
      return 'This expense no longer exists';
    }
  }
  return 'Something went wrong. Please try again';
}
