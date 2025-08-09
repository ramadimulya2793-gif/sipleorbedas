import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

class NotificationsSettingsPage extends StatefulWidget {
  const NotificationsSettingsPage({super.key});

  @override
  State<NotificationsSettingsPage> createState() =>
      _NotificationsSettingsPageState();
}

class _NotificationsSettingsPageState extends State<NotificationsSettingsPage> {
  bool _pushNotifications = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _bookingReminders = true;
  bool _paymentReminders = true;
  bool _promotionalNotifications = false;
  bool _newsAndUpdates = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  String _reminderTime = '1 jam sebelum';

  final List<String> _reminderOptions = [
    '10 detik sebelum', // For testing
    '30 menit sebelum',
    '1 jam sebelum',
    '2 jam sebelum',
    '1 hari sebelum',
  ];

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
  }

  Future<void> _loadNotificationSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _pushNotifications = prefs.getBool('push_notifications') ?? true;
        _emailNotifications = prefs.getBool('email_notifications') ?? true;
        _smsNotifications = prefs.getBool('sms_notifications') ?? false;
        _bookingReminders = prefs.getBool('booking_reminders') ?? true;
        _paymentReminders = prefs.getBool('payment_reminders') ?? true;
        _promotionalNotifications =
            prefs.getBool('promotional_notifications') ?? false;
        _newsAndUpdates = prefs.getBool('news_and_updates') ?? true;
        _soundEnabled = prefs.getBool('sound_enabled') ?? true;
        _vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
        _reminderTime = prefs.getString('reminder_time') ?? '1 jam sebelum';
      });
    } catch (e) {
      print('❌ Error loading notification settings: $e');
    }
  }

  Future<void> _saveNotificationSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('push_notifications', _pushNotifications);
      await prefs.setBool('email_notifications', _emailNotifications);
      await prefs.setBool('sms_notifications', _smsNotifications);
      await prefs.setBool('booking_reminders', _bookingReminders);
      await prefs.setBool('payment_reminders', _paymentReminders);
      await prefs.setBool(
          'promotional_notifications', _promotionalNotifications);
      await prefs.setBool('news_and_updates', _newsAndUpdates);
      await prefs.setBool('sound_enabled', _soundEnabled);
      await prefs.setBool('vibration_enabled', _vibrationEnabled);
      await prefs.setString('reminder_time', _reminderTime);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengaturan notifikasi berhasil disimpan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error saving notification settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan pengaturan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Pengaturan Notifikasi',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _saveNotificationSettings,
            child: const Text(
              'Simpan',
              style: TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // General Notifications Section
            _buildSectionCard(
              title: 'Notifikasi Umum',
              icon: Icons.notifications,
              children: [
                _buildSwitchTile(
                  title: 'Notifikasi Push',
                  subtitle: 'Terima notifikasi push di aplikasi',
                  value: _pushNotifications,
                  onChanged: (value) {
                    setState(() {
                      _pushNotifications = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Notifikasi Email',
                  subtitle: 'Terima notifikasi melalui email',
                  value: _emailNotifications,
                  onChanged: (value) {
                    setState(() {
                      _emailNotifications = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Notifikasi SMS',
                  subtitle: 'Terima notifikasi melalui SMS',
                  value: _smsNotifications,
                  onChanged: (value) {
                    setState(() {
                      _smsNotifications = value;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Booking Notifications Section
            _buildSectionCard(
              title: 'Notifikasi Pemesanan',
              icon: Icons.calendar_today,
              children: [
                _buildSwitchTile(
                  title: 'Pengingat Pemesanan',
                  subtitle: 'Dapatkan pengingat untuk pemesanan',
                  value: _bookingReminders,
                  onChanged: (value) {
                    setState(() {
                      _bookingReminders = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Pengingat Pembayaran',
                  subtitle: 'Dapatkan pengingat untuk pembayaran',
                  value: _paymentReminders,
                  onChanged: (value) {
                    setState(() {
                      _paymentReminders = value;
                    });
                  },
                ),
                _buildDropdownTile(
                  title: 'Waktu Pengingat',
                  subtitle: 'Kapan pengingat dikirim',
                  value: _reminderTime,
                  items: _reminderOptions,
                  onChanged: (value) {
                    setState(() {
                      _reminderTime = value!;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Promotional Notifications Section
            _buildSectionCard(
              title: 'Notifikasi Promosi',
              icon: Icons.local_offer,
              children: [
                _buildSwitchTile(
                  title: 'Notifikasi Promosi',
                  subtitle: 'Terima penawaran dan diskon',
                  value: _promotionalNotifications,
                  onChanged: (value) {
                    setState(() {
                      _promotionalNotifications = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Berita & Update',
                  subtitle: 'Terima berita dan update aplikasi',
                  value: _newsAndUpdates,
                  onChanged: (value) {
                    setState(() {
                      _newsAndUpdates = value;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Sound & Vibration Section
            _buildSectionCard(
              title: 'Suara & Getaran',
              icon: Icons.volume_up,
              children: [
                _buildSwitchTile(
                  title: 'Suara Notifikasi',
                  subtitle: 'Aktifkan suara untuk notifikasi',
                  value: _soundEnabled,
                  onChanged: (value) {
                    setState(() {
                      _soundEnabled = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Getaran',
                  subtitle: 'Aktifkan getaran untuk notifikasi',
                  value: _vibrationEnabled,
                  onChanged: (value) {
                    setState(() {
                      _vibrationEnabled = value;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Quick Actions Section
            _buildSectionCard(
              title: 'Aksi Cepat',
              icon: Icons.settings,
              children: [
                _buildActionTile(
                  title: 'Test Notifikasi',
                  subtitle: 'Kirim notifikasi test',
                  icon: Icons.send,
                  onTap: () {
                    _showTestNotificationDialog();
                  },
                ),
                _buildActionTile(
                  title: 'Reset Pengaturan',
                  subtitle: 'Kembalikan ke pengaturan default',
                  icon: Icons.restore,
                  onTap: () {
                    _showResetDialog();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Colors.blue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownTile({
    required String title,
    required String subtitle,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              underline: const SizedBox(),
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Colors.green,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[400],
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTestNotificationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Test Notifikasi'),
          content: const Text(
            'Apakah Anda ingin mengirim notifikasi test?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _sendTestNotification();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Kirim Test'),
            ),
          ],
        );
      },
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reset Pengaturan'),
          content: const Text(
            'Apakah Anda yakin ingin mengembalikan semua pengaturan notifikasi ke default?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _resetToDefaults();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  void _sendTestNotification() async {
    try {
      await NotificationService.showTestNotification(context: context);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notifikasi pengingat pembayaran berhasil dikirim!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error sending test notification: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim notifikasi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _resetToDefaults() {
    setState(() {
      _pushNotifications = true;
      _emailNotifications = true;
      _smsNotifications = false;
      _bookingReminders = true;
      _paymentReminders = true;
      _promotionalNotifications = false;
      _newsAndUpdates = true;
      _soundEnabled = true;
      _vibrationEnabled = true;
      _reminderTime = '1 jam sebelum';
    });

    _saveNotificationSettings();
  }
}
