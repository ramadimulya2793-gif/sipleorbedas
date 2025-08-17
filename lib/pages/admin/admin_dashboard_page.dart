import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'kelola_lapangan_page.dart';
import 'kelola_booking_page.dart';
import 'kelola_user_page.dart';
import 'laporan_page.dart';
import 'send_message_page.dart';
import 'vip_management_page.dart';
import 'kelola_voucher_page.dart';
import '../../services/target_service.dart';
import '../../services/supabase_booking_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();

  // Static method untuk refresh dashboard dari halaman lain
  static Future<void> refreshDashboardFromOutside() async {
    await _AdminDashboardPageState.refreshDashboardFromOutside();
  }
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  // Static instance untuk callback
  static _AdminDashboardPageState? _instance;

  final String _selectedPeriod = 'Hari Ini';
  final List<String> _periods = [
    'Hari Ini',
    'Minggu Ini',
    'Bulan Ini',
    'Tahun Ini'
  ];
  final TargetService _targetService = TargetService();
  final SupabaseBookingService _bookingService = SupabaseBookingService();

  // Statistics data
  Map<String, dynamic> _statistics = {
    'totalBookings': 0,
    'activeBookings': 0,
    'completedBookings': 0,
    'pendingBookings': 0,
    'totalRevenue': 0.0,
  };

  int _totalUsers = 0;
  List<Map<String, dynamic>> _recentBookings = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  // Chat related variables
  bool _hasUnreadChat = false;
  bool _isChatOpen = false;
  bool _isChatMinimized = false; // Add minimize state
  List<Map<String, dynamic>> _chatMessages = [];
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _chatUsers = []; // List user yang pernah chat
  Map<String, int> _unreadCounts = {}; // Track unread messages per user
  bool _showChatUsers = false; // Track which tab is selected
  final TextEditingController _chatController = TextEditingController();
  String _selectedUserId = '';
  String _selectedUserName = '';
  String? _selectedUserPhotoUrl;

  @override
  void initState() {
    super.initState();
    _instance = this;
    print('✅ AdminDashboardPage instance set: $_instance');
    _targetService.loadTarget();
    _targetService.addListener(_onTargetServiceChanged);
    _loadDashboardData();
    _loadUsers();
    _loadChatUsers();
    _startChatListener();
    _startBookingListener(); // Start booking listener
  }

  void _onTargetServiceChanged() {
    if (mounted) {
      print('🔍 Debug: _onTargetServiceChanged triggered. Rebuilding UI.');
      setState(() {});
    }
  }

  // Refresh dashboard data
  Future<void> _refreshDashboard() async {
    if (_isRefreshing || !mounted) {
      print(
          '❌ Already refreshing or widget not mounted, skipping _refreshDashboard');
      return;
    }

    print('🔄 _refreshDashboard called');
    _isRefreshing = true;

    try {
      await _loadDashboardData();
      if (mounted) {
        await _targetService.updateCurrentRevenue();
      }
      print('✅ _refreshDashboard completed');
    } finally {
      _isRefreshing = false;
    }
  }

  // Static method untuk refresh dashboard dari halaman lain
  static Future<void> refreshDashboardFromOutside() async {
    print('🔄 refreshDashboardFromOutside called');
    if (_instance != null && _instance!.mounted) {
      print('✅ Instance found and mounted, refreshing dashboard...');
      try {
        await _instance!._refreshDashboard();
        print('✅ Dashboard refreshed successfully');
      } catch (e) {
        print('❌ Error refreshing dashboard: $e');
      }
    } else {
      print('❌ Instance not found or not mounted');
    }
  }

  @override
  void dispose() {
    _instance = null;
    _targetService.removeListener(_onTargetServiceChanged);
    super.dispose();
  }

  // Load dashboard data
  Future<void> _loadDashboardData() async {
    print('🔄 _loadDashboardData called');
    if (!mounted) {
      print('❌ Widget not mounted, skipping _loadDashboardData');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('🔍 Loading dashboard data...');
      print('🔍 Calling getBookingStatistics...');
      final statistics = await _bookingService.getBookingStatistics();
      print('📊 Statistics loaded: $statistics');

      if (!mounted) {
        print('❌ Widget not mounted after getBookingStatistics, stopping');
        return;
      }

      print('🔍 Calling getRecentBookings...');
      final recentBookings = await _bookingService.getRecentBookings();
      print('📊 Recent bookings loaded: ${recentBookings.length} bookings');

      // Load total users
      await _loadTotalUsers();

      // Update target service with current revenue
      await _targetService.updateCurrentRevenue();
      print('💰 Current revenue updated: ${_targetService.currentRevenue}');
      print('🎯 Yearly target: ${_targetService.yearlyTarget}');
      print(
          '📊 Progress percentage: ${(_targetService.progressPercentage * 100).toStringAsFixed(1)}%');

      if (mounted) {
        print('🔍 Setting state with ${recentBookings.length} bookings');
        setState(() {
          _statistics = statistics;
          _recentBookings = recentBookings;
          _isLoading = false;
        });
        print('✅ Dashboard data loaded successfully and setState called');
      } else {
        print('❌ Widget not mounted, cannot setState');
      }
    } catch (e) {
      print('❌ Error loading dashboard data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Load total users from database
  Future<void> _loadTotalUsers() async {
    try {
      final response =
          await Supabase.instance.client.from('profiles').select('id');

      setState(() {
        _totalUsers = response.length;
      });
      print('✅ Total users loaded: $_totalUsers');
    } catch (e) {
      print('❌ Error loading total users: $e');
      // Fallback to a default value
      setState(() {
        _totalUsers = 0;
      });
    }
  }

  // Load users from database
  Future<void> _loadUsers() async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('id, name')
          .neq('role', 'admin')
          .order('name');

      setState(() {
        _users = List<Map<String, dynamic>>.from(response);
      });
      print('✅ Users loaded: ${_users.length} users');
    } catch (e) {
      print('❌ Error loading users: $e');
    }
  }

  // Load chat users (users who have chatted with admin)
  Future<void> _loadChatUsers() async {
    try {
      // Get users who have sent messages to admin
      final response = await Supabase.instance.client
          .from('chat_messages')
          .select('from_user_id, to_user_id, created_at, is_read')
          .or('from_user_id.eq.admin,to_user_id.eq.admin')
          .order('created_at', ascending: false);

      // Get unique user IDs who have chatted
      Set<String> chatUserIds = {};
      Map<String, bool> userUnreadStatus = {};

      for (var message in response) {
        String userId = '';
        if (message['from_user_id'] == 'admin') {
          userId = message['to_user_id'];
        } else {
          userId = message['from_user_id'];
        }

        if (userId != 'admin') {
          chatUserIds.add(userId);
          // Check if user has unread messages
          if (message['to_user_id'] == 'admin' && message['is_read'] == false) {
            userUnreadStatus[userId] = true;
          }
        }
      }

      // Get user details for chat users
      List<Map<String, dynamic>> chatUsers = [];
      for (String userId in chatUserIds) {
        final userResponse = await Supabase.instance.client
            .from('profiles')
            .select('id, name')
            .eq('id', userId)
            .single();

        chatUsers.add({
          ...userResponse,
          'has_unread': userUnreadStatus[userId] ?? false,
        });
      }

      setState(() {
        _chatUsers = chatUsers;
      });
      print('✅ Chat users loaded: ${_chatUsers.length} users');

      // Load unread counts after users are loaded
      await _loadUnreadCounts();
    } catch (e) {
      print('❌ Error loading chat users: $e');
    }
  }

  // Load unread message counts for all users
  Future<void> _loadUnreadCounts() async {
    try {
      print('🔍 Loading unread counts for ${_chatUsers.length} users...');
      final Map<String, int> newUnreadCounts = {};

      for (final user in _chatUsers) {
        final userId = user['id'];
        final userName = user['name'] ?? 'User';
        print('🔍 Checking unread messages for user: $userName ($userId)');

        try {
          final response = await Supabase.instance.client
              .from('chat_messages')
              .select('id')
              .eq('to_user_id', 'admin')
              .eq('from_user_id', userId)
              .eq('is_read', false);

          final unreadCount = (response as List).length;
          newUnreadCounts[userId] = unreadCount;
          print('🔍 User $userName has $unreadCount unread messages');
        } catch (e) {
          print('❌ Error loading unread count for user $userId: $e');
          newUnreadCounts[userId] = 0;
        }
      }

      setState(() {
        _unreadCounts = newUnreadCounts;
      });
      print('✅ Unread counts loaded: $_unreadCounts');
    } catch (e) {
      print('❌ Error loading unread counts: $e');
    }
  }

  // Select user to chat with
  void _selectUser(String userId, String userName, String? photoUrl) {
    setState(() {
      _selectedUserId = userId;
      _selectedUserName = userName;
      _selectedUserPhotoUrl =
          null; // Set to null since avatar_url doesn't exist
    });
    _loadChatMessagesForUser(userId);
    _markMessagesAsReadForUser(
        userId); // Mark messages as read when user is selected
  }

  // Load chat messages for specific user
  Future<void> _loadChatMessagesForUser(String userId) async {
    try {
      final response = await Supabase.instance.client
          .from('chat_messages')
          .select('*')
          .or('from_user_id.eq.$userId,to_user_id.eq.$userId')
          .order('created_at', ascending: true)
          .limit(50);

      setState(() {
        _chatMessages = List<Map<String, dynamic>>.from(response);
      });
      print(
          '✅ Chat messages loaded for user $userId: ${_chatMessages.length} messages');
    } catch (e) {
      print('❌ Error loading chat messages: $e');
    }
  }

  // Start real-time chat listener
  void _startChatListener() {
    Supabase.instance.client
        .channel('chat_messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chat_messages',
          callback: (payload) {
            print('🔔 New chat message received: $payload');
            // Auto refresh chat messages if user is selected
            if (_selectedUserId.isNotEmpty) {
              _loadChatMessagesForUser(_selectedUserId);
            }
            // Auto refresh chat users list
            _loadChatUsers();
            // Auto refresh unread counts
            _loadUnreadCounts();
          },
        )
        .subscribe();
  }

  // Start real-time booking listener for automatic dashboard updates
  void _startBookingListener() {
    print('🔄 Starting real-time booking listener...');
    Supabase.instance.client
        .channel('bookings')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'bookings',
          callback: (payload) {
            print('🔔 New booking received: $payload');
            _refreshDashboard(); // Refresh dashboard data
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'bookings',
          callback: (payload) {
            print('🔔 Booking updated: $payload');
            _refreshDashboard(); // Refresh dashboard data
          },
        )
        .subscribe();
  }

  // Mark messages as read for specific user
  Future<void> _markMessagesAsReadForUser(String userId) async {
    try {
      await Supabase.instance.client
          .from('chat_messages')
          .update({'is_read': true})
          .eq('from_user_id', userId)
          .eq('to_user_id', 'admin')
          .eq('is_read', false);

      // Update unread count for this user
      setState(() {
        _unreadCounts[userId] = 0;
      });
      print('✅ Messages marked as read for user $userId');
    } catch (e) {
      print('❌ Error marking messages as read: $e');
    }
  }

  // Check for unread messages
  Future<void> _checkUnreadMessages() async {
    try {
      final response = await Supabase.instance.client
          .from('chat_messages')
          .select('*')
          .eq('is_read', false)
          .eq('to_user_id', 'admin');

      if (response.isNotEmpty) {
        setState(() {
          _hasUnreadChat = true;
        });
        print('🔴 Unread messages found: ${response.length}');
      } else {
        setState(() {
          _hasUnreadChat = false;
        });
      }
    } catch (e) {
      print('❌ Error checking unread messages: $e');
    }
  }

  // Reset all dashboard data
  Future<void> _resetDashboardData() async {
    // Show confirmation dialog
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reset Dashboard Data'),
          content: const Text(
            'Apakah Anda yakin ingin mereset semua data dashboard?\n\n'
            'Ini akan menghapus:\n'
            '• Semua booking data\n'
            '• Total pendapatan (Tercapainya akan jadi 0)\n'
            '• Semua statistik\n\n'
            'Target Tahunan akan tetap sama.\n'
            'Tindakan ini tidak dapat dibatalkan!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 86, 244, 54),
                foregroundColor: Colors.white,
              ),
              child: const Text('Reset Semua Data'),
            ),
          ],
        );
      },
    );

    if (shouldReset == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Clear all booking data and revenue
        await _bookingService.clearAllData();

        // Reset current revenue to real data
        await _targetService.resetToRealData();

        // Reload target service to get updated current revenue
        await _targetService.loadTarget();

        // Reload dashboard data
        await _loadDashboardData();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Semua data dashboard berhasil direset!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal reset data: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  // Send chat message
  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty || _selectedUserId.isEmpty) return;

    try {
      await Supabase.instance.client.from('chat_messages').insert({
        'from_user_id': 'admin',
        'to_user_id': _selectedUserId,
        'message': message.trim(),
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });

      _chatController.clear();
      _loadChatMessagesForUser(_selectedUserId);
      print('✅ Message sent successfully');
    } catch (e) {
      print('❌ Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim pesan'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Close chat popup
  void _closeChatPopup() {
    setState(() {
      _isChatOpen = false;
      _isChatMinimized = false; // Reset minimize state when closing
    });
  }

  void _toggleChatMinimize() {
    setState(() {
      _isChatMinimized = !_isChatMinimized;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              // Left Sidebar
              Container(
                width: 280,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.fromARGB(255, 0, 61, 41),
                      Color.fromARGB(255, 0, 90, 71)
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    // Logo Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 240,
                            height: 60,
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 255, 255, 255),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Image.asset(
                              'assets/logo/Logo_Sipelor.png',
                              width: 300, // Adjust width as needed
                              height: 55, // Adjust height as needed
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Menu Items
                    Expanded(
                      child: Column(
                        children: [
                          _buildMenuItem(
                            'Dashboard',
                            Icons.dashboard,
                            isActive: true,
                            onTap: () {},
                          ),

                          _buildMenuItem(
                            'Kelola Lapangan',
                            Icons.sports_soccer,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const KelolaLapanganPage(),
                                ),
                              );
                            },
                          ),
                          _buildMenuItem(
                            'Kelola Booking',
                            Icons.book_online,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const KelolaBookingPage(),
                                ),
                              );
                            },
                          ),
                          _buildMenuItem(
                            'Kelola User',
                            Icons.people,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const KelolaUserPage(),
                                ),
                              );
                            },
                          ),
                          _buildMenuItem(
                            'Kelola Event',
                            Icons.event,
                            onTap: () {
                              Navigator.of(context).pushNamed('/manage-events');
                            },
                          ),
                          _buildMenuItem(
                            'Voucher Kompensasi',
                            Icons.local_offer,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const KelolaVoucherPage(),
                                ),
                              );
                            },
                          ),
                          _buildMenuItem(
                            'Chat',
                            Icons.chat,
                            onTap: () {
                              setState(() {
                                _isChatOpen = true;
                              });
                            },
                          ),
                          _buildMenuItem(
                            'VIP Management',
                            Icons.star,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const VipManagementPage(),
                                ),
                              );
                            },
                          ),
                          _buildMenuItem(
                            'Laporan',
                            Icons.analytics,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const LaporanPage(),
                                ),
                              );
                            },
                          ),
                          _buildMenuItem(
                            'Pesan Umum',
                            Icons.message,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const SendMessagePage(),
                                ),
                              );
                            },
                          ),
                          // Removed Pesan Khusus and Pesan Darurat menu items as per user request
                        ],
                      ),
                    ),

                    // Logout Button
                    Container(
                      padding: const EdgeInsets.all(20),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context)
                                .pushReplacementNamed('/login');
                          },
                          icon: const Icon(Icons.logout, color: Colors.white),
                          label: const Text(
                            'Logout',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            elevation: 0,
                            side: const BorderSide(color: Colors.white30),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Main Content Area
              Expanded(
                child: Column(
                  children: [
                    // Top Header
                    Container(
                      height: 80,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 16),
                      decoration: const BoxDecoration(
                        color: Color.fromARGB(255, 0, 61, 41),
                        boxShadow: [
                          BoxShadow(
                            color: Color.fromARGB(31, 0, 165, 102),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.menu, size: 24, color: Colors.white),
                          const SizedBox(width: 20),
                          Text(
                            '${_getGreeting()} | Hi, ${_getAdminName()}!',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color:
                                      const Color.fromARGB(255, 255, 255, 255)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  _getCurrentDateTime(),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.access_time,
                                    size: 16,
                                    color: Color.fromARGB(255, 255, 255, 255)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Main Content
                    Expanded(
                      child: Container(
                        color: const Color(0xFFF8FAFC),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Dashboard Title
                            const Text(
                              'Dashboard',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Dashboard',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // TARGET PENDAPATAN Section (Paling Atas)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF0EA5E9),
                                    Color(0xFF1E3A8A)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF0EA5E9)
                                        .withAlpha((255 * 0.3).round()),
                                    spreadRadius: 2,
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.trending_up,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Text(
                                          'TARGET PENDAPATAN',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _showEditTargetDialog(),
                                        icon: const Icon(
                                          Icons.edit,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _showRevenueOptionsDialog(),
                                        icon: const Icon(
                                          Icons.tune,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        tooltip: 'Atur Pendapatan',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Target Tahunan',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.white70,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _targetService.formatCurrency(
                                                  _targetService.yearlyTarget),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                const Text(
                                                  'Pendapatan Saat Ini',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.white70,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: _targetService
                                                            .isUsingRealData
                                                        ? Colors.green
                                                            .withAlpha(
                                                                (255 * 0.8)
                                                                    .round())
                                                        : Colors.orange
                                                            .withAlpha(
                                                                (255 * 0.8)
                                                                    .round()),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: Text(
                                                    _targetService
                                                            .isUsingRealData
                                                        ? 'REAL'
                                                        : 'MANUAL',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _targetService.formatCurrency(
                                                  _targetService
                                                      .currentRevenue),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  LinearProgressIndicator(
                                    value: _targetService.progressPercentage,
                                    backgroundColor:
                                        Colors.white.withOpacity(0.3),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            Colors.white),
                                    minHeight: 8,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${(_targetService.progressPercentage * 100).toStringAsFixed(1)}% dari target tahunan',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Statistics Cards Row 1
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(
                                    'TOTAL PENGGUNA',
                                    _totalUsers.toString(),
                                    Icons.people,
                                    Colors.orange,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildStatCard(
                                    'TOTAL BOOKING',
                                    _statistics['totalBookings'].toString(),
                                    Icons.book_online,
                                    Colors.orange,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildStatCard(
                                    'BOOKING AKTIF',
                                    _statistics['activeBookings'].toString(),
                                    Icons.check_circle,
                                    Colors.orange,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildStatCard(
                                    'BOOKING SELESAI',
                                    _statistics['completedBookings'].toString(),
                                    Icons.done_all,
                                    Colors.orange,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Statistics Cards Row 2
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatusCard(
                                    'BOOKING PENGAJUAN',
                                    _statistics['pendingBookings'].toString(),
                                    Icons.pending,
                                    const Color(0xFFFFE4B5),
                                    Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildStatusCard(
                                    'BOOKING DISETUJUI',
                                    _statistics['activeBookings'].toString(),
                                    Icons.check_circle,
                                    const Color(0xFFE8F5E8),
                                    Colors.green,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildStatusCard(
                                    'PENDAPATAN BULAN INI',
                                    _bookingService.formatCurrency(
                                        _statistics['totalRevenue']),
                                    Icons.attach_money,
                                    const Color(0xFFFFE4B5),
                                    Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildStatusCard(
                                    'PENDAPATAN TAHUN INI',
                                    _bookingService.formatCurrency(
                                        _statistics['totalRevenue'] * 12),
                                    Icons.trending_up,
                                    const Color(0xFFE8F5E8),
                                    Colors.green,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Recent Bookings Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Booking Terbaru',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: _refreshDashboard,
                                      icon: const Icon(Icons.refresh, size: 20),
                                      tooltip: 'Refresh Data',
                                    ),
                                    IconButton(
                                      onPressed: _resetDashboardData,
                                      icon: const Icon(Icons.delete_forever,
                                          size: 20),
                                      tooltip: 'Reset Semua Data',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Recent Bookings List
                            if (_isLoading)
                              const Center(
                                child: CircularProgressIndicator(),
                              )
                            else if (_recentBookings.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.grey.shade200),
                                ),
                                child: const Center(
                                  child: Text(
                                    'Belum ada booking',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Expanded(
                                child: ListView.builder(
                                  itemCount: _recentBookings.length,
                                  itemBuilder: (context, index) {
                                    final booking = _recentBookings[index];
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: _buildRecentBookingCard(
                                        booking['fieldName'] ??
                                            'Lapangan Tidak Diketahui',
                                        booking['userName'] ??
                                            'User Tidak Diketahui',
                                        '${booking['date'] ?? 'Tanggal tidak diketahui'} ${booking['time'] ?? 'Waktu tidak diketahui'}',
                                        _bookingService.formatCurrency(
                                            booking['price'] ?? 0.0),
                                        booking['status'] ?? 'pending',
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _buildChatPopup(),
        ],
      ),
    );
  }

  Widget _buildMenuItem(String title, IconData icon,
      {bool isActive = false, VoidCallback? onTap}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Icon(
          icon,
          color: isActive ? Colors.white : Colors.white70,
          size: 20,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white70,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        tileColor:
            isActive ? Colors.white.withAlpha((255 * 0.2).round()) : null,
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha((255 * 0.1).round()),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String title, String value, IconData icon,
      Color bgColor, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentBookingCard(String fieldName, String userName, String date,
      String price, String status) {
    print('🔍 Building booking card:');
    print('  - Field Name: $fieldName');
    print('  - User Name: $userName');
    print('  - Date: $date');
    print('  - Price: $price');
    print('  - Status: $status');

    Color statusColor;
    switch (status) {
      case 'Confirmed':
        statusColor = Colors.green;
        break;
      case 'Pending':
        statusColor = Colors.orange;
        break;
      case 'Completed':
        statusColor = Colors.blue;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha((255 * 0.1).round()),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fieldName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Oleh: $userName',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    color: statusColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditTargetDialog() {
    final TextEditingController targetController = TextEditingController(
      text: (_targetService.yearlyTarget / 1000000).toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Edit Target Pendapatan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Masukkan target pendapatan bulanan (dalam juta rupiah):',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target (Juta Rupiah)',
                  border: OutlineInputBorder(),
                  suffixText: 'Juta',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                // Make it async
                final target = double.tryParse(targetController.text);
                if (target != null && target > 0) {
                  await _targetService // Await the saveTarget call
                      .saveTarget(target * 1000000); // Convert to rupiah
                  Navigator.of(context).pop(); // Close the dialog

                  // Ensure UI rebuilds before showing snackbar
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Target berhasil diubah menjadi ${_targetService.formatCurrency(_targetService.yearlyTarget)}'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Masukkan angka yang valid'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _showRevenueOptionsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Atur Pendapatan Saat Ini'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  'Target Tahunan: ${_targetService.formatCurrency(_targetService.yearlyTarget)}'),
              const SizedBox(height: 8),
              Text(
                  'Pendapatan Saat Ini: ${_targetService.formatCurrency(_targetService.currentRevenue)}'),
              const SizedBox(height: 16),
              const Text('Pilih opsi:'),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.trending_up, color: Colors.green),
                title: const Text('Set ke Target (100%)'),
                subtitle: const Text('Pendapatan = Target Tahunan'),
                onTap: () async {
                  await _targetService.setRevenueToTarget();
                  Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pendapatan diset ke target tahunan'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.trending_up, color: Colors.orange),
                title: const Text('Set ke 75% Target'),
                subtitle: const Text('Pendapatan = 75% dari Target'),
                onTap: () async {
                  await _targetService.setRevenueToPercentage(75);
                  Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pendapatan diset ke 75% target'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.trending_up, color: Colors.blue),
                title: const Text('Set ke 50% Target'),
                subtitle: const Text('Pendapatan = 50% dari Target'),
                onTap: () async {
                  await _targetService.setRevenueToPercentage(50);
                  Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pendapatan diset ke 50% target'),
                        backgroundColor: Colors.blue,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.trending_up, color: Colors.red),
                title: const Text('Set ke 25% Target'),
                subtitle: const Text('Pendapatan = 25% dari Target'),
                onTap: () async {
                  await _targetService.setRevenueToPercentage(25);
                  Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pendapatan diset ke 25% target'),
                        backgroundColor: Colors.blue,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.refresh, color: Colors.grey),
                title: const Text('Reset ke Data Real'),
                subtitle: const Text('Ambil dari database booking'),
                onTap: () async {
                  await _targetService.resetToRealData();
                  Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pendapatan direset ke data real'),
                        backgroundColor: Colors.grey,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.sync, color: Colors.blue),
                title: const Text('Refresh Data Real'),
                subtitle: const Text('Update dari database terbaru'),
                onTap: () async {
                  await _targetService.updateCurrentRevenue();
                  Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Data real diperbarui'),
                        backgroundColor: Colors.blue,
                      ),
                    );
                  }
                },
              ),
            ],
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

  String _getAdminName() {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        // Coba ambil nama dari user metadata atau email
        return user.userMetadata?['name'] ??
            user.email?.split('@')[0] ??
            'Admin';
      }
      return 'Admin';
    } catch (e) {
      print('Error getting admin name: $e');
      return 'Admin';
    }
  }

  String _getGreeting() {
    final DateTime now = DateTime.now();
    if (now.hour >= 5 && now.hour < 12) {
      return 'Selamat Pagi';
    } else if (now.hour >= 12 && now.hour < 15) {
      return 'Selamat Siang';
    } else if (now.hour >= 15 && now.hour < 18) {
      return 'Selamat Sore';
    } else {
      return 'Selamat Malam';
    }
  }

  String _getCurrentDateTime() {
    final DateTime now = DateTime.now();

    // Array nama bulan dalam bahasa Indonesia
    final List<String> monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];

    final String day = now.day.toString();
    final String month = monthNames[now.month - 1];
    final String year = now.year.toString();
    final String hour = now.hour.toString().padLeft(2, '0');
    final String minute = now.minute.toString().padLeft(2, '0');

    return '$day $month $year $hour:$minute';
  }

  // Format timestamp for chat messages
  String _formatMessageTime(String? timestamp) {
    if (timestamp == null) return '';

    try {
      final DateTime messageTime = DateTime.parse(timestamp);
      final DateTime now = DateTime.now();
      final Duration difference = now.difference(messageTime);

      // If same day, show time only
      if (messageTime.year == now.year &&
          messageTime.month == now.month &&
          messageTime.day == now.day) {
        return '${messageTime.hour.toString().padLeft(2, '0')}:${messageTime.minute.toString().padLeft(2, '0')}';
      }

      // If yesterday, show "Kemarin"
      if (difference.inDays == 1) {
        return 'Kemarin ${messageTime.hour.toString().padLeft(2, '0')}:${messageTime.minute.toString().padLeft(2, '0')}';
      }

      // If within a week, show day name
      if (difference.inDays < 7) {
        final List<String> dayNames = [
          'Senin',
          'Selasa',
          'Rabu',
          'Kamis',
          'Jumat',
          'Sabtu',
          'Minggu'
        ];
        final String dayName = dayNames[messageTime.weekday - 1];
        return '$dayName ${messageTime.hour.toString().padLeft(2, '0')}:${messageTime.minute.toString().padLeft(2, '0')}';
      }

      // If older, show date
      return '${messageTime.day}/${messageTime.month}/${messageTime.year} ${messageTime.hour.toString().padLeft(2, '0')}:${messageTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  // Chat popup widget
  Widget _buildChatPopup() {
    if (!_isChatOpen) return const SizedBox.shrink();

    return Positioned(
      right: 20,
      bottom: 20,
      child: _isChatMinimized ? _buildMinimizedChat() : _buildFullChat(),
    );
  }

  // Minimized chat widget
  Widget _buildMinimizedChat() {
    return Container(
      width: 300,
      height: 60,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Chat icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF1E3A8A),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
            ),
            child: Stack(
              children: [
                const Icon(Icons.chat, color: Colors.white, size: 24),
                if (_hasUnreadChat)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Chat info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Chat dengan User',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  if (_selectedUserName.isNotEmpty)
                    Text(
                      'Dengan: $_selectedUserName',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Action buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: _toggleChatMinimize,
                icon: const Icon(Icons.expand_less, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
              ),
              IconButton(
                onPressed: _closeChatPopup,
                icon: const Icon(Icons.close, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Full chat widget (sederhana)
  Widget _buildFullChat() {
    return Container(
      width: 500,
      height: 600,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Chat header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF1E3A8A),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.chat, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Chat dengan User',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _toggleChatMinimize,
                  icon: const Icon(Icons.remove, color: Colors.white, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                ),
                IconButton(
                  onPressed: _closeChatPopup,
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                ),
              ],
            ),
          ),

          // Chat content with user list
          Expanded(
            child: Row(
              children: [
                // User list sidebar (35% width)
                Container(
                  width: 250,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    border: Border(
                      right: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Header for users with tabs
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.people,
                                    size: 16, color: Colors.grey),
                                SizedBox(width: 6),
                                Text(
                                  'Users',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _showChatUsers = false;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: !_showChatUsers
                                            ? const Color(0xFF1E3A8A)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'All Users',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: !_showChatUsers
                                              ? Colors.white
                                              : Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _showChatUsers = true;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _showChatUsers
                                            ? const Color(0xFF1E3A8A)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Chat Users',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: _showChatUsers
                                                  ? Colors.white
                                                  : Colors.grey,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          if (_unreadCounts.values.fold(0,
                                                  (sum, count) => sum + count) >
                                              0) ...[
                                            const SizedBox(width: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                _unreadCounts.values
                                                    .fold(
                                                        0,
                                                        (sum, count) =>
                                                            sum + count)
                                                    .toString(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 8,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Users list
                      Expanded(
                        child: _showChatUsers
                            ? (_chatUsers.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Belum ada chat',
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 12),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _chatUsers.length,
                                    itemBuilder: (context, index) {
                                      final chatUser = _chatUsers[index];
                                      final isSelected =
                                          chatUser['id'] == _selectedUserId;
                                      final unreadCount =
                                          _unreadCounts[chatUser['id']] ?? 0;

                                      return ListTile(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        leading: Stack(
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade300,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.person,
                                                color: Colors.grey.shade600,
                                                size: 18,
                                              ),
                                            ),
                                            if (unreadCount > 0)
                                              Positioned(
                                                right: 0,
                                                top: 0,
                                                child: Container(
                                                  width: 12,
                                                  height: 12,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Colors.red,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        title: Row(
                                          children: [
                                            Text(
                                              chatUser['name'] ?? 'User',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: isSelected
                                                    ? Colors.black
                                                    : Colors.grey.shade600,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (unreadCount > 0) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  unreadCount.toString(),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        subtitle: Text(
                                          unreadCount > 0
                                              ? '$unreadCount pesan baru'
                                              : 'Klik untuk chat',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: unreadCount > 0
                                                ? Colors.red
                                                : Colors.grey.shade600,
                                            fontWeight: unreadCount > 0
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                        selected: isSelected,
                                        selectedTileColor:
                                            const Color(0xFF1E3A8A)
                                                .withOpacity(0.1),
                                        tileColor: unreadCount > 0
                                            ? Colors.red.withOpacity(0.05)
                                            : null,
                                        onTap: () => _selectUser(
                                          chatUser['id'],
                                          chatUser['name'] ?? 'User',
                                          null,
                                        ),
                                      );
                                    },
                                  ))
                            : (_users.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Belum ada user',
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 12),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _users.length,
                                    itemBuilder: (context, index) {
                                      final user = _users[index];
                                      final isSelected =
                                          user['id'] == _selectedUserId;

                                      return ListTile(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        leading: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade300,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.person,
                                            color: Colors.grey.shade600,
                                            size: 16,
                                          ),
                                        ),
                                        title: Text(
                                          user['name'] ?? 'User',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            color: isSelected
                                                ? Colors.black
                                                : Colors.grey.shade600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        selected: isSelected,
                                        selectedTileColor:
                                            const Color(0xFF1E3A8A)
                                                .withOpacity(0.1),
                                        onTap: () => _selectUser(
                                          user['id'],
                                          user['name'] ?? 'User',
                                          null,
                                        ),
                                      );
                                    },
                                  )),
                      ),
                    ],
                  ),
                ),

                // Chat area (70% width)
                Expanded(
                  child: _selectedUserId.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Pilih user untuk mulai chat',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            // Selected user header
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border(
                                  bottom:
                                      BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.person,
                                      color: Colors.grey.shade600,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _selectedUserName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Chat messages
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                child: _chatMessages.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'Belum ada pesan',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      )
                                    : ListView.builder(
                                        itemCount: _chatMessages.length,
                                        itemBuilder: (context, index) {
                                          final message = _chatMessages[index];
                                          final isFromAdmin =
                                              message['from_user_id'] ==
                                                  'admin';

                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 4),
                                            child: Row(
                                              mainAxisAlignment: isFromAdmin
                                                  ? MainAxisAlignment.start
                                                  : MainAxisAlignment.end,
                                              children: [
                                                if (isFromAdmin) ...[
                                                  const Icon(
                                                      Icons
                                                          .admin_panel_settings,
                                                      size: 16,
                                                      color: Color(0xFF1E3A8A)),
                                                  const SizedBox(width: 4),
                                                ],
                                                Flexible(
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(8),
                                                    decoration: BoxDecoration(
                                                      color: isFromAdmin
                                                          ? Colors.grey.shade200
                                                          : const Color(
                                                              0xFF1E3A8A),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                    child: Text(
                                                      message['message'] ?? '',
                                                      style: TextStyle(
                                                        color: isFromAdmin
                                                            ? Colors.black
                                                            : Colors.white,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                if (!isFromAdmin) ...[
                                                  const SizedBox(width: 4),
                                                  const Icon(Icons.person,
                                                      size: 16,
                                                      color: Colors.grey),
                                                ],
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ),

                            // Chat input
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border(
                                  top: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _chatController,
                                      decoration: InputDecoration(
                                        hintText: 'Ketik pesan...',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                      ),
                                      onSubmitted: (value) =>
                                          _sendMessage(value),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: () =>
                                        _sendMessage(_chatController.text),
                                    icon: const Icon(Icons.send),
                                    style: IconButton.styleFrom(
                                      backgroundColor: const Color(0xFF1E3A8A),
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
