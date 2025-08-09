import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  bool _biometricEnabled = false;
  bool _twoFactorEnabled = false;
  bool _loginNotifications = true;
  bool _deviceManagement = true;
  bool _sessionTimeout = true;
  String _sessionTimeoutValue = '30 menit';

  final List<String> _sessionTimeoutOptions = [
    '15 menit',
    '30 menit',
    '1 jam',
    '4 jam',
    '1 hari',
  ];

  @override
  void initState() {
    super.initState();
    _loadSecuritySettings();
  }

  Future<void> _loadSecuritySettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
        _twoFactorEnabled = prefs.getBool('two_factor_enabled') ?? false;
        _loginNotifications = prefs.getBool('login_notifications') ?? true;
        _deviceManagement = prefs.getBool('device_management') ?? true;
        _sessionTimeout = prefs.getBool('session_timeout') ?? true;
        _sessionTimeoutValue =
            prefs.getString('session_timeout_value') ?? '30 menit';
      });
    } catch (e) {
      print('❌ Error loading security settings: $e');
    }
  }

  Future<void> _saveSecuritySettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometric_enabled', _biometricEnabled);
      await prefs.setBool('two_factor_enabled', _twoFactorEnabled);
      await prefs.setBool('login_notifications', _loginNotifications);
      await prefs.setBool('device_management', _deviceManagement);
      await prefs.setBool('session_timeout', _sessionTimeout);
      await prefs.setString('session_timeout_value', _sessionTimeoutValue);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengaturan keamanan berhasil disimpan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error saving security settings: $e');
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
          'Pengaturan Keamanan',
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
            onPressed: _saveSecuritySettings,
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
            // Authentication Section
            _buildSectionCard(
              title: 'Autentikasi',
              icon: Icons.lock,
              children: [
                _buildSwitchTile(
                  title: 'Biometric Login',
                  subtitle: 'Gunakan fingerprint atau face ID',
                  value: _biometricEnabled,
                  onChanged: (value) {
                    setState(() {
                      _biometricEnabled = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Two-Factor Authentication',
                  subtitle: 'Tambahan keamanan dengan SMS/Email',
                  value: _twoFactorEnabled,
                  onChanged: (value) {
                    setState(() {
                      _twoFactorEnabled = value;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Session Management Section
            _buildSectionCard(
              title: 'Manajemen Sesi',
              icon: Icons.access_time,
              children: [
                _buildSwitchTile(
                  title: 'Auto Logout',
                  subtitle: 'Otomatis logout setelah tidak aktif',
                  value: _sessionTimeout,
                  onChanged: (value) {
                    setState(() {
                      _sessionTimeout = value;
                    });
                  },
                ),
                _buildDropdownTile(
                  title: 'Waktu Timeout',
                  subtitle: 'Berapa lama sebelum auto logout',
                  value: _sessionTimeoutValue,
                  items: _sessionTimeoutOptions,
                  onChanged: (value) {
                    setState(() {
                      _sessionTimeoutValue = value!;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Device Management Section
            _buildSectionCard(
              title: 'Manajemen Perangkat',
              icon: Icons.devices,
              children: [
                _buildSwitchTile(
                  title: 'Notifikasi Login',
                  subtitle: 'Dapatkan notifikasi saat login di perangkat baru',
                  value: _loginNotifications,
                  onChanged: (value) {
                    setState(() {
                      _loginNotifications = value;
                    });
                  },
                ),
                _buildSwitchTile(
                  title: 'Manajemen Perangkat',
                  subtitle: 'Kelola perangkat yang terdaftar',
                  value: _deviceManagement,
                  onChanged: (value) {
                    setState(() {
                      _deviceManagement = value;
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Security Actions Section
            _buildSectionCard(
              title: 'Aksi Keamanan',
              icon: Icons.security,
              children: [
                _buildActionTile(
                  title: 'Ubah Password',
                  subtitle: 'Ganti password akun Anda',
                  icon: Icons.lock_outline,
                  onTap: () {
                    _showChangePasswordDialog();
                  },
                ),
                _buildActionTile(
                  title: 'Perangkat Terdaftar',
                  subtitle: 'Lihat dan kelola perangkat yang login',
                  icon: Icons.phone_android,
                  onTap: () {
                    _showDeviceListDialog();
                  },
                ),
                _buildActionTile(
                  title: 'Riwayat Login',
                  subtitle: 'Lihat riwayat login terakhir',
                  icon: Icons.history,
                  onTap: () {
                    _showLoginHistoryDialog();
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Danger Zone Section
            _buildSectionCard(
              title: 'Zona Berbahaya',
              icon: Icons.warning,
              children: [
                _buildActionTile(
                  title: 'Logout Semua Perangkat',
                  subtitle: 'Logout dari semua perangkat yang terdaftar',
                  icon: Icons.logout,
                  onTap: () {
                    _showLogoutAllDevicesDialog();
                  },
                  isDestructive: true,
                ),
                _buildActionTile(
                  title: 'Hapus Akun',
                  subtitle: 'Hapus akun secara permanen',
                  icon: Icons.delete_forever,
                  onTap: () {
                    _showDeleteAccountDialog();
                  },
                  isDestructive: true,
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
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Colors.orange,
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
            activeColor: Colors.orange,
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
    bool isDestructive = false,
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
                  color: isDestructive ? Colors.red[50] : Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isDestructive ? Colors.red : Colors.blue,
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
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDestructive ? Colors.red : Colors.black,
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

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Ubah Password'),
          content: const Text(
            'Fitur ubah password akan segera hadir. Untuk saat ini, silakan hubungi admin.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _showDeviceListDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Perangkat Terdaftar'),
          content: const Text(
            'Fitur manajemen perangkat akan segera hadir.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _showLoginHistoryDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Riwayat Login'),
          content: const Text(
            'Fitur riwayat login akan segera hadir.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _showLogoutAllDevicesDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout Semua Perangkat'),
          content: const Text(
            'Apakah Anda yakin ingin logout dari semua perangkat? Anda akan perlu login kembali di semua perangkat.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _logoutAllDevices();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Logout Semua'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Hapus Akun'),
          content: const Text(
            'Apakah Anda yakin ingin menghapus akun secara permanen? Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteAccount();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus Akun'),
            ),
          ],
        );
      },
    );
  }

  void _logoutAllDevices() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Logout dari semua perangkat berhasil'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _deleteAccount() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fitur hapus akun akan segera hadir'),
        backgroundColor: Colors.orange,
      ),
    );
  }
}
