import 'package:supabase_flutter/supabase_flutter.dart';

/// The signed-in user as the UI sees it (the UI never touches Supabase's User).
class AppUser {
  const AppUser({required this.id, required this.email, required this.name});

  /// Used when no name was saved at sign-up (e.g. account made in the dashboard).
  static const String defaultName = 'Me';

  final String id;
  final String email;
  final String name;

  factory AppUser.fromSupabase(User user) {
    final metaName = (user.userMetadata?['name'] as String?)?.trim();
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      name: (metaName == null || metaName.isEmpty) ? defaultName : metaName,
    );
  }
}
