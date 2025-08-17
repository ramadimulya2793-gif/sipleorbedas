import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomePageRefreshHelper {
  static Future<void> refreshUserProfile(BuildContext context) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('name, avatar_url')
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        // You can use a state management solution or event bus to notify HomePage to update UI
        print('✅ User profile refreshed: ${response['name']}');
      }
    } catch (e) {
      print('❌ Error refreshing user profile: $e');
    }
  }
}
