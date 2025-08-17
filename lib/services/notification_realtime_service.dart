import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationRealtimeService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Subscribe to real-time notifications for a user
  StreamSubscription<List<Map<String, dynamic>>> subscribeToUserNotifications(
      String userId, void Function(Map<String, dynamic>) onNotification) {
    final stream = _supabase
        .from('notifications_new:user_id=eq.$userId')
        .stream(primaryKey: ['id']).listen((List<Map<String, dynamic>> data) {
      for (final notification in data) {
        onNotification(notification);
      }
    });

    return stream;
  }

  // Unsubscribe from a subscription
  void unsubscribe(
      StreamSubscription<List<Map<String, dynamic>>> subscription) {
    subscription.cancel();
  }
}
