import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatAdminPage extends StatefulWidget {
  const ChatAdminPage({super.key});

  @override
  State<ChatAdminPage> createState() => _ChatAdminPageState();
}

class _ChatAdminPageState extends State<ChatAdminPage> {
  List<Map<String, dynamic>> _chatMessages = [];
  List<Map<String, dynamic>> _users = [];
  Map<String, int> _unreadCounts = {}; // Track unread messages per user
  final TextEditingController _messageController = TextEditingController();
  bool _isLoading = true;
  String _selectedUserId = '';
  String _selectedUserName = '';
  String? _selectedUserPhotoUrl;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _startChatListener();
  }

  // Load unread message counts for all users
  Future<void> _loadUnreadCounts() async {
    try {
      print('🔍 Loading unread counts for ${_users.length} users...');
      final Map<String, int> newUnreadCounts = {};

      for (final user in _users) {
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

  // Load all users from database
  Future<void> _loadUsers() async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('id, name, avatar_url')
          .neq('role', 'admin')
          .order('name');

      setState(() {
        _users = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
      print('✅ Users loaded: ${_users.length} users');

      // Load unread counts after users are loaded
      await _loadUnreadCounts();
    } catch (e) {
      print('❌ Error loading users: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Load chat messages for selected user
  Future<void> _loadChatMessages(String userId) async {
    try {
      // Try to use the function first, fallback to direct query if function doesn't exist
      try {
        final response = await Supabase.instance.client
            .rpc('get_chat_messages_with_names', params: {
          'user_id_param': userId,
        });

        if (response != null) {
          setState(() {
            _chatMessages = List<Map<String, dynamic>>.from(response);
          });
          print('✅ Chat messages loaded: ${_chatMessages.length} messages');
        }
      } catch (functionError) {
        print('⚠️ Function not found, using direct query: $functionError');
        // Fallback to direct query
        final response = await Supabase.instance.client
            .from('chat_messages')
            .select('*')
            .or('from_user_id.eq.$userId,to_user_id.eq.$userId')
            .order('created_at', ascending: true)
            .limit(100);

        setState(() {
          _chatMessages = List<Map<String, dynamic>>.from(response);
        });
        print(
            '✅ Chat messages loaded (fallback): ${_chatMessages.length} messages');
      }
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

            // Immediately update unread count for the specific user
            final fromUserId = payload.newRecord['from_user_id'];
            final toUserId = payload.newRecord['to_user_id'];

            print('🔔 New message - From: $fromUserId, To: $toUserId');

            // If message is from user to admin, update unread count
            if (toUserId == 'admin' && fromUserId != 'admin') {
              final currentCount = _unreadCounts[fromUserId] ?? 0;
              setState(() {
                _unreadCounts[fromUserId] = currentCount + 1;
              });
              print(
                  '🔔 Updated unread count for user $fromUserId: ${currentCount + 1}');
              print('🔔 All unread counts: $_unreadCounts');
            }

            // Auto refresh chat messages if user is selected
            if (_selectedUserId.isNotEmpty) {
              _loadChatMessages(_selectedUserId);
            }

            // Auto refresh unread counts
            _loadUnreadCounts();
          },
        )
        .subscribe();
  }

  // Send message as admin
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

      _messageController.clear();
      _loadChatMessages(_selectedUserId);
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

  // Select user to chat with
  void _selectUser(String userId, String userName, String? photoUrl) {
    setState(() {
      _selectedUserId = userId;
      _selectedUserName = userName;
      _selectedUserPhotoUrl = photoUrl;
    });
    _loadChatMessages(userId);
    _markMessagesAsRead(userId);
  }

  // Mark messages as read for specific user
  Future<void> _markMessagesAsRead(String userId) async {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat dengan User'),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Row(
        children: [
          // User list sidebar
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
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.people, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Daftar User',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (_unreadCounts.values
                              .fold(0, (sum, count) => sum + count) >
                          0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _unreadCounts.values
                                .fold(0, (sum, count) => sum + count)
                                .toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // User list
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _users.isEmpty
                          ? const Center(
                              child: Text(
                                'Belum ada user',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _users.length,
                              itemBuilder: (context, index) {
                                final user = _users[index];
                                final isSelected =
                                    user['id'] == _selectedUserId;

                                final unreadCount =
                                    _unreadCounts[user['id']] ?? 0;

                                print(
                                    '🔍 Rendering user ${user['name']} with unread count: $unreadCount');

                                return ListTile(
                                  leading: Stack(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade300,
                                          shape: BoxShape.circle,
                                        ),
                                        child: user['avatar_url'] != null
                                            ? ClipOval(
                                                child: Image.network(
                                                  user['avatar_url'],
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error,
                                                      stackTrace) {
                                                    return Icon(
                                                      Icons.person,
                                                      color:
                                                          Colors.grey.shade600,
                                                      size: 20,
                                                    );
                                                  },
                                                ),
                                              )
                                            : Icon(
                                                Icons.person,
                                                color: Colors.grey.shade600,
                                                size: 20,
                                              ),
                                      ),
                                      if (unreadCount > 0)
                                        Positioned(
                                          right: 0,
                                          top: 0,
                                          child: Container(
                                            padding: const EdgeInsets.all(2),
                                            decoration: BoxDecoration(
                                              color: Colors.red,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            constraints: const BoxConstraints(
                                              minWidth: 16,
                                              minHeight: 16,
                                            ),
                                            child: Text(
                                              unreadCount > 99
                                                  ? '99+'
                                                  : unreadCount.toString(),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Text(
                                              user['name'] ?? 'User',
                                              style: TextStyle(
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                            if (unreadCount > 0) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: Colors.red,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (unreadCount > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.red,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            unreadCount > 99
                                                ? '99+'
                                                : unreadCount.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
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
                                      const Color(0xFF1E3A8A).withOpacity(0.1),
                                  tileColor: unreadCount > 0
                                      ? Colors.red.withOpacity(0.05)
                                      : null,
                                  onTap: () => _selectUser(
                                    user['id'],
                                    user['name'] ?? 'User',
                                    user['avatar_url'],
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),

          // Chat area
          Expanded(
            child: _selectedUserId.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Pilih user untuk mulai chat',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // Chat header
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                shape: BoxShape.circle,
                              ),
                              child: _selectedUserPhotoUrl != null
                                  ? ClipOval(
                                      child: Image.network(
                                        _selectedUserPhotoUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Icon(
                                            Icons.person,
                                            color: Colors.grey.shade600,
                                            size: 20,
                                          );
                                        },
                                      ),
                                    )
                                  : Icon(
                                      Icons.person,
                                      color: Colors.grey.shade600,
                                      size: 20,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedUserName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'Online',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Chat messages
                      Expanded(
                        child: _chatMessages.isEmpty
                            ? const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline,
                                      size: 64,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 16),
                                    Text(
                                      'Belum ada pesan',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Mulai chat dengan user ini',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _chatMessages.length,
                                itemBuilder: (context, index) {
                                  final message = _chatMessages[index];
                                  final isFromAdmin =
                                      message['from_user_id'] == 'admin';

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      mainAxisAlignment: isFromAdmin
                                          ? MainAxisAlignment.end
                                          : MainAxisAlignment.start,
                                      children: [
                                        if (!isFromAdmin) ...[
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade300,
                                              shape: BoxShape.circle,
                                            ),
                                            child: _selectedUserPhotoUrl != null
                                                ? ClipOval(
                                                    child: Image.network(
                                                      _selectedUserPhotoUrl!,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (context,
                                                          error, stackTrace) {
                                                        return Icon(
                                                          Icons.person,
                                                          color: Colors
                                                              .grey.shade600,
                                                          size: 16,
                                                        );
                                                      },
                                                    ),
                                                  )
                                                : Icon(
                                                    Icons.person,
                                                    color: Colors.grey.shade600,
                                                    size: 16,
                                                  ),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: isFromAdmin
                                                  ? Colors.grey.shade200
                                                  : const Color(0xFF1E3A8A),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                if (isFromAdmin) ...[
                                                  const Text(
                                                    'Admin SIPELOR',
                                                    style: TextStyle(
                                                      color: Colors.black54,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                ],
                                                Text(
                                                  message['message'] ?? '',
                                                  style: TextStyle(
                                                    color: isFromAdmin
                                                        ? Colors.black
                                                        : Colors.white,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _formatMessageTime(
                                                      message['created_at']),
                                                  style: TextStyle(
                                                    color: isFromAdmin
                                                        ? Colors.grey
                                                        : Colors.white70,
                                                    fontSize: 10,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (isFromAdmin) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF1E3A8A),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.admin_panel_settings,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ],
                                        if (isFromAdmin) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF1E3A8A),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.admin_panel_settings,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),

                      // Message input
                      Container(
                        padding: const EdgeInsets.all(16),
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
                                controller: _messageController,
                                decoration: InputDecoration(
                                  hintText: 'Ketik pesan...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide:
                                        BorderSide(color: Colors.grey.shade300),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide:
                                        BorderSide(color: Colors.grey.shade300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: const BorderSide(
                                        color: Color(0xFF1E3A8A)),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                                onSubmitted: (value) => _sendMessage(value),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFF1E3A8A),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                onPressed: () =>
                                    _sendMessage(_messageController.text),
                                icon:
                                    const Icon(Icons.send, color: Colors.white),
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

  String _formatMessageTime(String? timestamp) {
    if (timestamp == null) return '';

    try {
      final DateTime messageTime = DateTime.parse(timestamp);
      final DateTime now = DateTime.now();
      final Duration difference = now.difference(messageTime);

      if (difference.inDays > 0) {
        return '${messageTime.day}/${messageTime.month}/${messageTime.year}';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} jam yang lalu';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} menit yang lalu';
      } else {
        return 'Baru saja';
      }
    } catch (e) {
      return '';
    }
  }
}
