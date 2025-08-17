import 'package:flutter/material.dart';
import '../widgets/elegant_notification_widget.dart';

class NotificationHelper {
  static void showSuccess(
    BuildContext context, {
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) {
    ElegantNotification.show(
      context,
      title: title,
      message: message,
      type: NotificationType.success,
      duration: duration,
    );
  }

  static void showError(
    BuildContext context, {
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) {
    ElegantNotification.show(
      context,
      title: title,
      message: message,
      type: NotificationType.error,
      duration: duration,
    );
  }

  static void showWarning(
    BuildContext context, {
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) {
    ElegantNotification.show(
      context,
      title: title,
      message: message,
      type: NotificationType.warning,
      duration: duration,
    );
  }

  static void showInfo(
    BuildContext context, {
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) {
    ElegantNotification.show(
      context,
      title: title,
      message: message,
      type: NotificationType.info,
      duration: duration,
    );
  }
}
