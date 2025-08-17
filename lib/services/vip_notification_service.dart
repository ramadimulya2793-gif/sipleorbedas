import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VipNotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Send notification to user when booking is overridden
  Future<bool> sendOverrideNotification({
    required String userId,
    required String fieldName,
    required String bookingDate,
    required String timeSlot,
  }) async {
    try {
      await _supabase.from('notifications').insert({
        'user_id': userId,
        'title': 'Booking Dibatalkan',
        'message':
            'Booking Anda untuk $fieldName pada $bookingDate $timeSlot dibatalkan karena digunakan oleh pimpinan. Silakan pilih waktu lain atau hubungi admin untuk kompensasi.',
        'type': 'cancelled',
        'created_at': DateTime.now().toIso8601String(),
        'is_read': false,
      });
      return true;
    } catch (e) {
      print('Error sending override notification: $e');
      return false;
    }
  }

  // Send success notification to admin
  void showSuccessNotification(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Send error notification to admin
  void showErrorNotification(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
