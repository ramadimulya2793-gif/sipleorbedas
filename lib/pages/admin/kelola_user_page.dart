import 'package:flutter/material.dart';
import '../../services/supabase_user_service.dart';
import '../../services/excel_export_service.dart';
import '../../services/pdf_export_service.dart';

class KelolaUserPage extends StatefulWidget {
  const KelolaUserPage({super.key});

  @override
  State<KelolaUserPage> createState() => _KelolaUserPageState();
}

class _KelolaUserPageState extends State<KelolaUserPage> {
  final SupabaseUserService _userService = SupabaseUserService();
  final ExcelExportService _excelService = ExcelExportService();
  final PdfExportService _pdfService = PdfExportService();

  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  // Search & Filter
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final List<String> _filterOptions = ['All', 'Active', 'Inactive'];

  // Bulk Actions
  Set<String> _selectedUsers = {};
  bool _isSelectMode = false;

  // User Analytics
  Map<String, int> _userStats = {
    'total': 0,
    'active': 0,
    'inactive': 0,
    'new': 0,
  };

  // Activity Log
  List<Map<String, dynamic>> _activityLog = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _loadActivityLog();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 Loading users...');
      final allUsers = await _userService.getAllUsers();
      print('📊 Loaded ${allUsers.length} users');

      // Debug: Print each user's status
      for (int i = 0; i < allUsers.length; i++) {
        final user = allUsers[i];
        print(
            '👤 User ${i + 1}: ${user['name']} - is_active: ${user['is_active']} (type: ${user['is_active'].runtimeType})');
      }

      // Calculate user statistics
      _calculateUserStats(allUsers);

      setState(() {
        _users = allUsers;
        _isLoading = false;
      });
      print('✅ Users loaded and state updated');
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('❌ Error loading users: $e');
    }
  }

  void _calculateUserStats(List<Map<String, dynamic>> users) {
    int total = users.length;
    int active = 0;
    int inactive = 0;
    int newUsers = 0;

    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    for (final user in users) {
      if (_convertToBool(user['is_active'])) {
        active++;
      } else {
        inactive++;
      }

      // Check if user is new (created within last 30 days)
      if (user['created_at'] != null) {
        try {
          final createdAt = DateTime.parse(user['created_at']);
          if (createdAt.isAfter(thirtyDaysAgo)) {
            newUsers++;
          }
        } catch (e) {
          print('❌ Error parsing created_at: $e');
        }
      }
    }

    _userStats = {
      'total': total,
      'active': active,
      'inactive': inactive,
      'new': newUsers,
    };
  }

  Future<void> _loadActivityLog() async {
    // Simulate loading activity log
    _activityLog = [
      {
        'action': 'User Updated',
        'description': 'Status user "ramadimulya" diubah menjadi aktif',
        'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
        'admin': 'superadmin',
      },
      {
        'action': 'User Deleted',
        'description': 'User "testuser" dihapus dari sistem',
        'timestamp': DateTime.now().subtract(const Duration(days: 1)),
        'admin': 'superadmin',
      },
      {
        'action': 'Bulk Export',
        'description': 'Data user diexport ke Excel',
        'timestamp': DateTime.now().subtract(const Duration(days: 2)),
        'admin': 'superadmin',
      },
    ];
  }

  List<Map<String, dynamic>> get _filteredUsers {
    List<Map<String, dynamic>> filtered = _users;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((user) {
        final name = (user['name'] ?? '').toString().toLowerCase();
        final email = (user['email'] ?? '').toString().toLowerCase();
        final query = _searchQuery.toLowerCase();
        return name.contains(query) || email.contains(query);
      }).toList();
    }

    // Apply status filter
    if (_selectedFilter != 'All') {
      filtered = filtered.where((user) {
        final isActive = _convertToBool(user['is_active']);
        return (_selectedFilter == 'Active' && isActive) ||
            (_selectedFilter == 'Inactive' && !isActive);
      }).toList();
    }

    return filtered;
  }

  // Bulk Actions
  void _toggleSelectMode() {
    setState(() {
      _isSelectMode = !_isSelectMode;
      if (!_isSelectMode) {
        _selectedUsers.clear();
      }
    });
  }

  void _toggleUserSelection(String userId) {
    setState(() {
      if (_selectedUsers.contains(userId)) {
        _selectedUsers.remove(userId);
      } else {
        _selectedUsers.add(userId);
      }
    });
  }

  void _selectAllUsers() {
    setState(() {
      _selectedUsers =
          _filteredUsers.map((user) => user['id'].toString()).toSet();
    });
  }

  void _deselectAllUsers() {
    setState(() {
      _selectedUsers.clear();
    });
  }

  Future<void> _bulkUpdateStatus(String status) async {
    if (_selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih user terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      int successCount = 0;
      for (final userId in _selectedUsers) {
        final result =
            await _userService.updateUserStatus(userId, status, 'profiles');
        if (result['success']) {
          successCount++;
        }
      }

      await _loadUsers();
      _selectedUsers.clear();
      _isSelectMode = false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Berhasil mengubah status $successCount user'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _bulkDeleteUsers() async {
    if (_selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih user terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Yakin ingin menghapus ${_selectedUsers.length} user?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        int successCount = 0;
        for (final userId in _selectedUsers) {
          final result = await _userService.deleteUser(userId, 'profiles');
          if (result['success']) {
            successCount++;
          }
        }

        await _loadUsers();
        _selectedUsers.clear();
        _isSelectMode = false;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Berhasil menghapus $successCount user'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Export Functions
  Future<void> _exportToExcel() async {
    try {
      await _excelService.exportUsers(_filteredUsers);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data berhasil diexport ke Excel'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal export: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _exportToPdf() async {
    try {
      await _pdfService.exportUsers(_filteredUsers);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data berhasil diexport ke PDF'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal export: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showUserAnalytics() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Analytics User'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAnalyticsCard('Total User', _userStats['total']!,
                  Icons.people, Colors.blue),
              const SizedBox(height: 12),
              _buildAnalyticsCard('User Aktif', _userStats['active']!,
                  Icons.check_circle, Colors.green),
              const SizedBox(height: 12),
              _buildAnalyticsCard('User Nonaktif', _userStats['inactive']!,
                  Icons.cancel, Colors.red),
              const SizedBox(height: 12),
              _buildAnalyticsCard('User Baru (30 hari)', _userStats['new']!,
                  Icons.person_add, Colors.orange),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsCard(
      String title, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  value.toString(),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showActivityLog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activity Log'),
        content: SizedBox(
          width: 500,
          height: 400,
          child: _activityLog.isEmpty
              ? const Center(
                  child: Text('Belum ada aktivitas'),
                )
              : ListView.builder(
                  itemCount: _activityLog.length,
                  itemBuilder: (context, index) {
                    final activity = _activityLog[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: Icon(
                          _getActivityIcon(activity['action']),
                          color: _getActivityColor(activity['action']),
                        ),
                        title: Text(activity['action']),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(activity['description']),
                            Text(
                              _formatTimestamp(activity['timestamp']),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                        trailing: Text(
                          activity['admin'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  IconData _getActivityIcon(String action) {
    switch (action) {
      case 'User Updated':
        return Icons.edit;
      case 'User Deleted':
        return Icons.delete;
      case 'Bulk Export':
        return Icons.file_download;
      default:
        return Icons.info;
    }
  }

  Color _getActivityColor(String action) {
    switch (action) {
      case 'User Updated':
        return Colors.blue;
      case 'User Deleted':
        return Colors.red;
      case 'Bulk Export':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} hari yang lalu';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} jam yang lalu';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} menit yang lalu';
    } else {
      return 'Baru saja';
    }
  }

  Widget _buildStatChip(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateUserStatus(
      String userId, String newStatus, String table) async {
    try {
      print(
          '🔄 Updating user status: userId=$userId, newStatus=$newStatus, table=$table');

      final result =
          await _userService.updateUserStatus(userId, newStatus, table);

      print('📊 Update result: $result');

      if (result['success']) {
        print('✅ Status update successful, refreshing data...');
        // Refresh data immediately after successful update
        await _loadUsers();
        print('✅ Data refreshed after status update');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        print('❌ Status update failed: ${result['message']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error updating user status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteUser(String userId, String table) async {
    try {
      final result = await _userService.deleteUser(userId, table);
      if (result['success']) {
        await _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Detail User ${user['id'] ?? 'N/A'}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('ID User', user['id'] ?? 'N/A'),
                _buildDetailRow('Nama', user['name'] ?? 'Nama Tidak Diketahui'),
                _buildDetailRow(
                    'Email', user['email'] ?? 'Email Tidak Diketahui'),
                _buildDetailRow(
                    'Phone', user['phone'] ?? 'Phone Tidak Diketahui'),
                _buildDetailRow('Role', user['role'] ?? 'user'),
                _buildDetailRow('Status',
                    _getStatusDisplayName(_convertToBool(user['is_active']))),
                _buildDetailRow(
                    'Dibuat', user['created_at'] ?? 'Waktu Tidak Diketahui'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _getStatusDisplayName(bool isActive) {
    return isActive ? 'Aktif' : 'Tidak Aktif';
  }

  Color _getStatusColor(bool status) {
    return status ? Colors.green : Colors.red;
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.6),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 16, color: Colors.grey.shade700),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            '$label: $value',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(bool isActive) {
    // Debug: Print the actual value and type
    print(
        '🔍 Building status row - isActive: $isActive (type: ${isActive.runtimeType})');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isActive
                ? Colors.green.withOpacity(0.2)
                : Colors.red.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(isActive ? Icons.check_circle : Icons.cancel,
              size: 16, color: isActive ? Colors.green : Colors.red),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            'Status: ${_getStatusDisplayName(isActive)}',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola User'),
        backgroundColor: const Color(0xFF09FF00),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: Column(
              children: [
                // Search Bar
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Cari user berdasarkan nama atau email...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white,
                      ),
                      child: DropdownButton<String>(
                        value: _selectedFilter,
                        underline: Container(),
                        items: _filterOptions.map((String filter) {
                          return DropdownMenuItem<String>(
                            value: filter,
                            child: Text(filter),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedFilter = newValue!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Action Buttons Row
                Row(
                  children: [
                    // Analytics Button
                    ElevatedButton.icon(
                      onPressed: _showUserAnalytics,
                      icon: const Icon(Icons.analytics, size: 16),
                      label: const Text('Analytics'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Activity Log Button
                    ElevatedButton.icon(
                      onPressed: _showActivityLog,
                      icon: const Icon(Icons.history, size: 16),
                      label: const Text('Activity Log'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Export Excel Button
                    ElevatedButton.icon(
                      onPressed: _exportToExcel,
                      icon: const Icon(Icons.table_chart, size: 16),
                      label: const Text('Export Excel'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Export PDF Button
                    ElevatedButton.icon(
                      onPressed: _exportToPdf,
                      icon: const Icon(Icons.picture_as_pdf, size: 16),
                      label: const Text('Export PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const Spacer(),

                    // Bulk Actions Section
                    if (_isSelectMode) ...[
                      Text(
                        '${_selectedUsers.length} user dipilih',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _bulkUpdateStatus('true'),
                        icon: const Icon(Icons.check_circle, size: 16),
                        label: const Text('Aktifkan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _bulkUpdateStatus('false'),
                        icon: const Icon(Icons.cancel, size: 16),
                        label: const Text('Nonaktifkan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _bulkDeleteUsers,
                        icon: const Icon(Icons.delete, size: 16),
                        label: const Text('Hapus'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _toggleSelectMode,
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Batal'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ] else ...[
                      ElevatedButton.icon(
                        onPressed: _toggleSelectMode,
                        icon: const Icon(Icons.select_all, size: 16),
                        label: const Text('Bulk Actions'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],

                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _loadUsers,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh Data',
                    ),
                  ],
                ),

                // User Stats
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildStatChip('Total', _userStats['total']!, Colors.blue),
                    const SizedBox(width: 8),
                    _buildStatChip(
                        'Aktif', _userStats['active']!, Colors.green),
                    const SizedBox(width: 8),
                    _buildStatChip(
                        'Nonaktif', _userStats['inactive']!, Colors.red),
                    const SizedBox(width: 8),
                    _buildStatChip(
                        'Baru (30 hari)', _userStats['new']!, Colors.orange),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredUsers.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada user yang ditemukan',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(1),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.8,
                        ),
                        itemCount: _filteredUsers.length,
                        itemBuilder: (context, index) {
                          final user = _filteredUsers[index];
                          // Generate different colors for each card
                          final List<Color> cardColors = [
                            const Color(0xFFE3F2FD), // Light Blue
                            const Color(0xFFF3E5F5), // Light Purple
                            const Color(0xFFE8F5E8), // Light Green
                            const Color(0xFFFFF3E0), // Light Orange
                            const Color(0xFFFCE4EC), // Light Pink
                            const Color(0xFFE0F2F1), // Light Teal
                            const Color(0xFFF1F8E9), // Light Lime
                            const Color(0xFFFBE9E7), // Light Red
                          ];
                          final Color cardColor =
                              cardColors[index % cardColors.length];

                          return Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    cardColor,
                                    cardColor.withOpacity(0.7),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Checkbox for bulk selection
                                        if (_isSelectMode) ...[
                                          Checkbox(
                                            value: _selectedUsers.contains(
                                                user['id'].toString()),
                                            onChanged: (bool? value) {
                                              _toggleUserSelection(
                                                  user['id'].toString());
                                            },
                                            activeColor:
                                                const Color(0xFF1E3A8A),
                                          ),
                                          const SizedBox(width: 8),
                                        ],

                                        // User Photo and Email
                                        Expanded(
                                          child: Row(
                                            children: [
                                              // User Photo
                                              Container(
                                                width: 80,
                                                height: 80,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withOpacity(0.8),
                                                    width: 2,
                                                  ),
                                                ),
                                                child: ClipOval(
                                                  child: user['avatar_url'] !=
                                                              null &&
                                                          user['avatar_url']
                                                              .toString()
                                                              .isNotEmpty
                                                      ? Image.network(
                                                          user['avatar_url'],
                                                          fit: BoxFit.cover,
                                                          errorBuilder:
                                                              (context, error,
                                                                  stackTrace) {
                                                            return Container(
                                                              color: Colors
                                                                  .white
                                                                  .withOpacity(
                                                                      0.8),
                                                              child: Icon(
                                                                Icons.person,
                                                                size: 40,
                                                                color: Colors
                                                                    .grey
                                                                    .shade700,
                                                              ),
                                                            );
                                                          },
                                                        )
                                                      : Container(
                                                          color: Colors.white
                                                              .withOpacity(0.8),
                                                          child: Icon(
                                                            Icons.person,
                                                            size: 40,
                                                            color: Colors
                                                                .grey.shade700,
                                                          ),
                                                        ),
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              // Email
                                              Expanded(
                                                child: Text(
                                                  user['name'] ??
                                                      'Nama Tidak Diketahui',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.grey.shade800,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Menu Button
                                        Container(
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.8),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: PopupMenuButton<String>(
                                            icon: Icon(Icons.more_vert,
                                                size: 16,
                                                color: Colors.grey.shade700),
                                            onSelected: (value) {
                                              if (value == 'details') {
                                                _showUserDetails(user);
                                              } else if (value == 'activate' &&
                                                  _convertToBool(
                                                          user['is_active']) ==
                                                      false) {
                                                _updateUserStatus(
                                                    user['id'],
                                                    'true',
                                                    user['table'] ?? 'users');
                                              } else if (value ==
                                                      'deactivate' &&
                                                  _convertToBool(
                                                          user['is_active']) ==
                                                      true) {
                                                _updateUserStatus(
                                                    user['id'],
                                                    'false',
                                                    user['table'] ?? 'users');
                                              } else if (value == 'delete') {
                                                _showDeleteConfirmation(user);
                                              }
                                            },
                                            itemBuilder:
                                                (BuildContext context) => [
                                              const PopupMenuItem<String>(
                                                value: 'details',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.info,
                                                        color: Colors.blue),
                                                    SizedBox(width: 8),
                                                    Text('Detail'),
                                                  ],
                                                ),
                                              ),
                                              if (_convertToBool(
                                                      user['is_active']) ==
                                                  false)
                                                const PopupMenuItem<String>(
                                                  value: 'activate',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.check_circle,
                                                          color: Colors.green),
                                                      SizedBox(width: 8),
                                                      Text('Aktifkan'),
                                                    ],
                                                  ),
                                                ),
                                              if (_convertToBool(
                                                      user['is_active']) ==
                                                  true)
                                                const PopupMenuItem<String>(
                                                  value: 'deactivate',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.cancel,
                                                          color: Colors.orange),
                                                      SizedBox(width: 8),
                                                      Text('Nonaktifkan'),
                                                    ],
                                                  ),
                                                ),
                                              const PopupMenuItem<String>(
                                                value: 'delete',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.delete,
                                                        color: Colors.red),
                                                    SizedBox(width: 8),
                                                    Text('Hapus'),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _buildInfoRow(
                                              Icons.email,
                                              'Email',
                                              user['email'] ??
                                                  'Email Tidak Diketahui'),
                                          const SizedBox(height: 3),
                                          _buildInfoRow(
                                              Icons.phone,
                                              'Phone',
                                              user['phone'] ??
                                                  'Phone Tidak Diketahui'),
                                          const SizedBox(height: 3),
                                          _buildInfoRow(Icons.person, 'Role',
                                              user['role'] ?? 'user'),
                                          const SizedBox(height: 3),
                                          _buildStatusRow(_convertToBool(
                                              user['is_active'])),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Hapus User'),
          content: Text(
            'Apakah Anda yakin ingin menghapus user "${user['name'] ?? 'Nama Tidak Diketahui'}"?\n\n'
            'Tindakan ini tidak dapat dibatalkan!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteUser(user['id'], user['table'] ?? 'users');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  bool _convertToBool(dynamic value) {
    print('🔄 Converting to bool: $value (type: ${value.runtimeType})');

    if (value == null) {
      print('📝 Value is null, returning false');
      return false;
    }
    if (value is bool) {
      print('📝 Value is bool: $value');
      return value;
    }
    if (value is String) {
      final result = value.toLowerCase() == 'true';
      print('📝 Value is string: "$value" -> $result');
      return result;
    }
    if (value is int) {
      final result = value == 1;
      print('📝 Value is int: $value -> $result');
      return result;
    }
    print('📝 Unknown type, returning false');
    return false;
  }
}
