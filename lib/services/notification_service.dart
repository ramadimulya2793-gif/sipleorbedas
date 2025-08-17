import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';

class NotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<NotificationModel>> getNotifications() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return [];

      final response = await _supabase
          .from('notifications_new')
          .select('*')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(50);

      return response.map((e) => NotificationModel.fromJson(e)).toList();
    } catch (e) {
      print('Error getting notifications: $e');
      return [];
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return 0;

      final response = await _supabase
          .from('notifications_new')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false)
          .count();

      return response.count;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      await _supabase
          .from('notifications_new')
          .update({'is_read': true}).eq('id', id);
    } catch (e) {
      print('Error marking as read: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      await _supabase
          .from('notifications_new')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
    } catch (e) {
      print('Error marking all as read: $e');
    }
  }

  Stream<List<NotificationModel>> getNotificationsStream() {
    final user = _supabase.auth.currentUser;
    if (user == null) return Stream.empty();

    return _supabase
        .from('notifications_new')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .map((data) => data.map((e) => NotificationModel.fromJson(e)).toList());
  }

  Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    bool isSpecial = false,
    String? imageUrl,
  }) async {
    try {
      await _supabase.from('notifications_new').insert({
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        'is_special': isSpecial,
        'image_url': imageUrl,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  // Tambahan method initialize untuk kompatibilitas
  Future<void> initialize() async {
    // Bisa diisi dengan inisialisasi yang diperlukan, misal setup listener global
    print('NotificationService initialized');
  }

  // Tambahan method showTestNotification untuk testing
  static Future<void> showTestNotification(
      {required BuildContext context}) async {
    final snackBar = SnackBar(content: Text('Ini adalah notifikasi test'));
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  // Send a VIP override notification
  Future<void> sendVipOverrideNotification({
    required String userId,
    required String userName,
    required String fieldName,
    required String bookingDate,
    required String bookingTime,
  }) async {
    final title = 'Pembatalan Booking Darurat';
    final message =
        'Maaf, Booking atas nama $userName Lapangan $fieldName pada $bookingDate, jam $bookingTime telah Kami Cancel. Dikarenakan ada Urgensi dari Pimpinan, Silahkan Menghubungi admin untuk Pergantian Jadwal dan Voucher Kompensasi Bermain 2 Jam.';

    await sendNotification(
      userId: userId,
      title: title,
      message: message,
      type: 'Darurat', // Special type for emergency
    );
  }
}
