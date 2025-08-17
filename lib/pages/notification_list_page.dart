import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationListPage extends StatefulWidget {
  const NotificationListPage({super.key});

  @override
  State<NotificationListPage> createState() => _NotificationListPageState();
}

class _NotificationListPageState extends State<NotificationListPage> {
  final NotificationService _notificationService = NotificationService();
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  bool _showOnlyUnread = false;

  // State untuk expand/collapse notifikasi
  final Set<int> _expandedNotificationIds = {};

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _setupRealtimeListener();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    final notifications = await _notificationService.getNotifications();
    setState(() {
      _notifications = notifications;
      _isLoading = false;
    });
  }

  void _setupRealtimeListener() {
    _notificationService.getNotificationsStream().listen((notifications) {
      if (mounted) {
        setState(() {
          _notifications = notifications;
        });
      }
    });
  }

  Future<void> _markAsRead(int id) async {
    await _notificationService.markAsRead(id);
    _loadNotifications();
  }

  Future<void> _markAllAsRead() async {
    await _notificationService.markAllAsRead();
    _loadNotifications();
  }

  List<NotificationModel> get _filteredNotifications {
    if (_showOnlyUnread) {
      return _notifications.where((n) => !n.isRead).toList();
    }
    return _notifications;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Mulish',
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
            tooltip: 'Refresh',
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: _markAllAsRead,
                child: const Text('Tandai Semua Dibaca'),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredNotifications.isEmpty
              ? _buildEmptyState()
              : _buildNotificationList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _showOnlyUnread ? Icons.mark_email_read : Icons.notifications_none,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            _showOnlyUnread
                ? 'Tidak ada notifikasi belum dibaca'
                : 'Belum ada notifikasi',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontFamily: 'Mulish',
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _loadNotifications,
            child: const Text('Muat Ulang'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Semua'),
                      icon: Icon(Icons.list),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Belum Dibaca'),
                      icon: Icon(Icons.mark_email_unread),
                    ),
                  ],
                  selected: {_showOnlyUnread},
                  onSelectionChanged: (Set<bool> newSelection) {
                    setState(() {
                      _showOnlyUnread = newSelection.first;
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filteredNotifications.length,
                itemBuilder: (context, index) {
                  final notification = _filteredNotifications[index];
                  return _buildNotificationItem(notification);
                },
              ),
              if (_filteredNotifications.isEmpty)
                Positioned.fill(
                  child: _buildEmptyState(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationItem(NotificationModel notification) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: notification.isSpecial
            ? Colors.amber.withOpacity(0.1)
            : notification.isRead
                ? Colors.white
                : Colors.blue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: notification.isSpecial
              ? Colors.amber.withOpacity(0.3)
              : notification.isRead
                  ? Colors.transparent
                  : Colors.blue.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: _buildNotificationIcon(notification),
        title: _buildNotificationTitle(notification),
        subtitle: _buildNotificationSubtitle(notification),
        trailing: _buildNotificationActions(notification),
        onTap: () {
          if (!notification.isRead) {
            _markAsRead(notification.id);
          }
          if (notification.type == 'admin_message') {
            // Jika notifikasi dari admin, buka halaman chat admin
            Navigator.pushNamed(context, '/chat-admin');
          } else {
            Navigator.pushNamed(
              context,
              '/notification-detail',
              arguments: notification,
            );
          }
        },
      ),
    );
  }

  Widget _buildNotificationIcon(NotificationModel notification) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: _getIconColor(notification.type).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getIconColor(notification.type).withOpacity(0.3),
        ),
      ),
      child: Icon(
        _getIconData(notification.type),
        color: _getIconColor(notification.type),
        size: 24,
      ),
    );
  }

  Widget _buildNotificationTitle(NotificationModel notification) {
    return Row(
      children: [
        if (notification.isSpecial)
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.amber,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'Khusus',
              style: TextStyle(
                fontSize: 10,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        Expanded(
          child: Text(
            notification.title,
            style: TextStyle(
              fontWeight:
                  notification.isRead ? FontWeight.normal : FontWeight.bold,
              fontSize: 14,
              fontFamily: 'Mulish',
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationSubtitle(NotificationModel notification) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          notification.message,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontFamily: 'Mulish',
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          _formatTime(notification.createdAt),
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[500],
            fontFamily: 'Mulish',
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationActions(NotificationModel notification) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!notification.isRead)
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
            ),
          ),
        IconButton(
          icon: const Icon(Icons.check_circle_outline, size: 16),
          onPressed: () => _markAsRead(notification.id),
          tooltip: 'Tandai dibaca',
        ),
      ],
    );
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'booking':
        return Colors.green;
      case 'payment':
        return Colors.orange;
      case 'system':
        return Colors.blue;
      case 'promo':
        return Colors.purple;
      case 'special':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  IconData _getIconData(String type) {
    switch (type) {
      case 'booking':
        return Icons.book_online;
      case 'payment':
        return Icons.payment;
      case 'system':
        return Icons.notifications;
      case 'promo':
        return Icons.local_offer;
      case 'special':
        return Icons.star;
      default:
        return Icons.info;
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Baru saja';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} menit lalu';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} jam lalu';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }
}
