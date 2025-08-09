import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'home_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  List<Map<String, dynamic>> _chatMessages = [];
  final TextEditingController _messageController = TextEditingController();
  bool _isLoading = true;
  String _currentUserId = '';
  String _currentUserName = '';
  String? _currentUserPhotoUrl;

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
    _loadChatMessages();
    _startChatListener();
  }

  // Get current user info
  void _getCurrentUser() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.id;
        _currentUserName =
            user.userMetadata?['name'] ?? user.email?.split('@')[0] ?? 'User';
      });
      _loadUserProfile();
    }
  }

  // Load user profile from database
  Future<void> _loadUserProfile() async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('name, avatar_url')
          .eq('id', _currentUserId)
          .maybeSingle();

      if (response != null) {
        setState(() {
          _currentUserName = response['name'] ?? _currentUserName;
          _currentUserPhotoUrl = response['avatar_url'];
        });
        print(
            '✅ User profile loaded: $_currentUserName, photo: $_currentUserPhotoUrl');
      }
    } catch (e) {
      print('❌ Error loading user profile: $e');
    }
  }

  // Load chat messages from database
  Future<void> _loadChatMessages() async {
    try {
      // Try to use the function first, fallback to direct query if function doesn't exist
      try {
        final response = await Supabase.instance.client
            .rpc('get_chat_messages_with_names', params: {
          'user_id_param': _currentUserId,
        });

        if (response != null) {
          setState(() {
            _chatMessages = List<Map<String, dynamic>>.from(response);
            _isLoading = false;
          });
          print('✅ Chat messages loaded: ${_chatMessages.length} messages');
        }
      } catch (functionError) {
        print('⚠️ Function not found, using direct query: $functionError');
        // Fallback to direct query
        final response = await Supabase.instance.client
            .from('chat_messages')
            .select('*')
            .or('from_user_id.eq.$_currentUserId,to_user_id.eq.$_currentUserId')
            .order('created_at', ascending: true)
            .limit(100);

        setState(() {
          _chatMessages = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
        print(
            '✅ Chat messages loaded (fallback): ${_chatMessages.length} messages');
      }

      // Mark messages as read when user opens chat
      await _markMessagesAsRead();

      // Refresh chat count in home page
      await HomePage.refreshChatCount();
    } catch (e) {
      print('❌ Error loading chat messages: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Mark messages as read
  Future<void> _markMessagesAsRead() async {
    try {
      try {
        await Supabase.instance.client.rpc('mark_messages_as_read', params: {
          'user_id_param': _currentUserId,
        });
        print('✅ Messages marked as read');
      } catch (functionError) {
        print('⚠️ Function not found, using direct update: $functionError');
        // Fallback to direct update
        await Supabase.instance.client
            .from('chat_messages')
            .update({'is_read': true})
            .eq('to_user_id', _currentUserId)
            .eq('is_read', false);
        print('✅ Messages marked as read (fallback)');
      }
    } catch (e) {
      print('❌ Error marking messages as read: $e');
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
            // Auto refresh chat messages
            _loadChatMessages();
            // Auto refresh chat count in home page
            HomePage.refreshChatCount();

            // Show notification when admin sends message
            final fromUserId = payload.newRecord['from_user_id'];
            final toUserId = payload.newRecord['to_user_id'];

            if (fromUserId == 'admin' && toUserId == _currentUserId) {
              // Show snackbar notification
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.chat, color: Colors.white, size: 16),
                      SizedBox(width: 8),
                      Text('Admin mengirim pesan baru'),
                    ],
                  ),
                  backgroundColor: Color(0xFF1E3A8A),
                  duration: Duration(seconds: 3),
                ),
              );

              // Update chat count in home page to show notification dot
              HomePage.refreshChatCount();
            }
          },
        )
        .subscribe();
  }

  // Send message
  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    try {
      await Supabase.instance.client.from('chat_messages').insert({
        'from_user_id': _currentUserId,
        'to_user_id': 'admin',
        'message': message.trim(),
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });

      _messageController.clear();
      _loadChatMessages();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat dengan Admin'),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadChatMessages,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat header info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A8A),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings,
                    color: Color(0xFF1E3A8A),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin SIPELOR',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Online',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Chat messages
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _chatMessages.isEmpty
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
                              'Mulai chat dengan admin untuk bantuan',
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
                          final isFromUser =
                              message['from_user_id'] == _currentUserId;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              mainAxisAlignment: isFromUser
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                              children: [
                                if (!isFromUser) ...[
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
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isFromUser
                                          ? const Color(0xFF1E3A8A)
                                          : Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (isFromUser) ...[
                                          Text(
                                            _currentUserName,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                        ],
                                        Text(
                                          message['message'] ?? '',
                                          style: TextStyle(
                                            color: isFromUser
                                                ? Colors.white
                                                : Colors.black,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _formatMessageTime(
                                              message['created_at']),
                                          style: TextStyle(
                                            color: isFromUser
                                                ? Colors.white70
                                                : Colors.grey,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (isFromUser) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      shape: BoxShape.circle,
                                    ),
                                    child: _currentUserPhotoUrl != null
                                        ? ClipOval(
                                            child: Image.network(
                                              _currentUserPhotoUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Icon(
                                                  Icons.person,
                                                  color: Colors.grey.shade600,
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
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: const BorderSide(color: Color(0xFF1E3A8A)),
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
                    onPressed: () => _sendMessage(_messageController.text),
                    icon: const Icon(Icons.send, color: Colors.white),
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
