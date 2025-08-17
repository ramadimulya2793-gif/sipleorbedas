class VIPNotificationModel {
  final String id;
  final String title;
  final String message;
  final VIPNotificationType type;
  final VIPPriority priority;
  final DateTime timestamp;
  final bool isRead;
  final bool isEmergency;
  final int? emergencyLevel;
  final String? emergencySource;
  final Map<String, dynamic>? metadata;

  VIPNotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.priority,
    required this.timestamp,
    this.isRead = false,
    this.isEmergency = false,
    this.emergencyLevel,
    this.emergencySource,
    this.metadata,
  });

  factory VIPNotificationModel.fromJson(Map<String, dynamic> json) {
    return VIPNotificationModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: VIPNotificationType.values.firstWhere(
        (e) => e.toString() == 'VIPNotificationType.${json['type']}',
        orElse: () => VIPNotificationType.info,
      ),
      priority: VIPPriority.values.firstWhere(
        (e) => e.toString() == 'VIPPriority.${json['priority']}',
        orElse: () => VIPPriority.medium,
      ),
      timestamp:
          DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      isRead: json['isRead'] ?? false,
      isEmergency: json['isEmergency'] ?? false,
      emergencyLevel: json['emergencyLevel'],
      emergencySource: json['emergencySource'],
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'type': type.toString().split('.').last,
      'priority': priority.toString().split('.').last,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      'isEmergency': isEmergency,
      'emergencyLevel': emergencyLevel,
      'emergencySource': emergencySource,
      'metadata': metadata,
    };
  }

  static const VIPNotificationType info = VIPNotificationType.info;
  static const VIPNotificationType success = VIPNotificationType.success;
  static const VIPNotificationType warning = VIPNotificationType.warning;
  static const VIPNotificationType error = VIPNotificationType.error;
}

enum VIPNotificationType {
  info,
  success,
  warning,
  error,
  urgent,
  promotion,
  system,
}

enum VIPPriority {
  low,
  medium,
  high,
  critical,
  emergency,
}
