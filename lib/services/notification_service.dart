import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../widgets/custom_notification_widget.dart';

class NotificationService {
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
    print('✅ Notification service initialized (disabled)');
  }

  // static void _onNotificationTapped(NotificationResponse response) {
  //   print('🔔 Notification tapped: ${response.payload}');
  // }

  static Duration _parseReminderTime(String reminderTime) {
    switch (reminderTime) {
      case '30 menit sebelum':
        return const Duration(minutes: 30);
      case '1 jam sebelum':
        return const Duration(hours: 1);
      case '2 jam sebelum':
        return const Duration(hours: 2);
      case '1 hari sebelum':
        return const Duration(days: 1);
      case '10 detik sebelum':
        return const Duration(seconds: 10); // For testing
      default:
        return const Duration(hours: 1);
    }
  }

  static Future<void> scheduleBookingReminder({
    required String bookingId,
    required DateTime bookingDate,
    required String fieldName,
    required String timeSlot,
    String? customReminderTime,
  }) async {
    try {
      final isEnabled = await _isBookingRemindersEnabled();
      if (!isEnabled) {
        print('⚠️ Booking reminders are disabled');
        return;
      }

      final reminderTime =
          customReminderTime ?? await _getReminderTimeFromSettings();
      final reminderDuration = _parseReminderTime(reminderTime);

      DateTime reminderDateTime;
      if (reminderTime == '10 detik sebelum') {
        reminderDateTime = DateTime.now().add(const Duration(seconds: 10));
        print('🧪 Using test reminder time: 10 seconds from now');
      } else {
        reminderDateTime = bookingDate.subtract(reminderDuration);
      }

      if (!reminderDateTime.isAfter(DateTime.now())) {
        print(
            '⚠️ Reminder time is in the past, scheduling for 5 seconds from now');
        reminderDateTime = DateTime.now().add(const Duration(seconds: 5));
      }

      // const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      //   'booking_reminders',
      //   'Booking Reminders',
      //   channelDescription: 'Reminders for upcoming bookings',
      //   importance: Importance.high,
      //   priority: Priority.high,
      //   showWhen: true,
      //   enableVibration: true,
      //   enableLights: true,
      //   color: Color(0xFF2196F3),
      //   largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      //   styleInformation: BigTextStyleInformation(''),
      // );
      // const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
      //   presentAlert: true,
      //   presentBadge: true,
      //   presentSound: true,
      // );
      // const NotificationDetails notificationDetails = NotificationDetails(
      //   android: androidDetails,
      //   iOS: iOSDetails,
      // );

      // Schedule notification
      // await _notifications.zonedSchedule(
      //   int.parse(bookingId), // Use booking ID as notification ID
      //   '⏰ Pengingat Booking',
      //   'Anda memiliki booking lapangan $fieldName pada $timeSlot. Jangan lupa datang tepat waktu!',
      //   tz.TZDateTime.from(reminderDateTime, tz.local),
      //   notificationDetails,
      //   androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      //   uiLocalNotificationDateInterpretation:
      //       UILocalNotificationDateInterpretation.absoluteTime,
      //   payload: 'booking_reminder_$bookingId',
      // );

      print('✅ Reminder scheduled successfully for: $reminderDateTime');
    } catch (e) {
      print('❌ Error scheduling reminder: $e');
    }
  }

  static Future<void> cancelBookingReminder(String bookingId) async {
    try {
      // await _notifications.cancel(int.parse(bookingId));
      print('✅ Reminder cancelled for booking: $bookingId');
    } catch (e) {
      print('❌ Error cancelling reminder: $e');
    }
  }

  static Future<void> showTestNotification({BuildContext? context}) async {
    try {
      if (context != null) {
        CustomNotificationHelper.show(
          context: context,
          title: '💳 Pengingat Pembayaran',
          message: 'Jangan lupa selesaikan pembayaran booking Anda',
          imageAsset: 'assets/logo/icon_sipelor.png',
          backgroundColor: const Color(0xFF2196F3),
          duration: const Duration(seconds: 10),
          onTap: () {
            print('🔔 Payment reminder tapped');
          },
        );
      }

      // const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      //   'test_notifications',
      //   'Test Notifications',
      //   channelDescription: 'Test notifications for development',
      //   importance: Importance.high,
      //   priority: Priority.high,
      //   showWhen: true,
      //   enableVibration: true,
      //   enableLights: true,
      //   color: Color(0xFF4CAF50),
      //   largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      //   styleInformation: BigTextStyleInformation(''),
      // );
      // const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
      //   presentAlert: true,
      //   presentBadge: true,
      //   presentSound: true,
      // );
      // const NotificationDetails notificationDetails = NotificationDetails(
      //   android: androidDetails,
      //   iOS: iOSDetails,
      // );

      // await _notifications.show(
      //   999, // Test notification ID
      //   '🔔 Test Notifikasi',
      //   'Ini adalah notifikasi test dari Sipelor Bedas!',
      //   notificationDetails,
      //   payload: 'test_notification',
      // );

      print('✅ Test notification sent');
    } catch (e) {
      print('❌ Error showing test notification: $e');
    }
  }

  static Future<List<dynamic>> getPendingNotifications() async {
    try {
      // return await _notifications.pendingNotificationRequests();
      return []; // Return empty list as notifications are disabled
    } catch (e) {
      print('❌ Error getting pending notifications: $e');
      return [];
    }
  }

  static Future<void> cancelAllNotifications() async {
    try {
      // await _notifications.cancelAll();
      print('✅ All notifications cancelled');
    } catch (e) {
      print('❌ Error cancelling all notifications: $e');
    }
  }

  static Future<String> _getReminderTimeFromSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('reminder_time') ?? '1 jam sebelum';
  }

  static Future<bool> _isBookingRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('booking_reminders_enabled') ?? true;
  }
}
