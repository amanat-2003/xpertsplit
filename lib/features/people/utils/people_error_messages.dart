import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'person_name.dart';

/// Turns a people-related error into a short, user-safe message.
String peopleErrorMessage(Object error, {String? name}) {
  if (error is PostgrestException) {
    // 23505 = unique violation (same name, possibly added on another device).
    if (error.code == '23505') {
      return PersonName.duplicateMessage(name ?? 'that name');
    }
    // 23503 = foreign key violation: the person is used in a split/settlement.
    if (error.code == '23503') {
      return '${name ?? 'This person'} has expenses or settlements, '
          "so they can't be deleted";
    }
  }
  if (error is SocketException || error is AuthRetryableFetchException) {
    return 'No internet connection';
  }
  return 'Something went wrong. Please try again';
}
