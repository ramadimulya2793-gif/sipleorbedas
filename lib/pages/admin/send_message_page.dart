import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SendMessagePage extends StatefulWidget {
  const SendMessagePage({super.key});

  @override
  State<SendMessagePage> createState() => _SendMessagePageState();
}

class _SendMessagePageState extends State<SendMessagePage> {
  String? _selectedUserId = 'all';
  String _messageType = 'Umum';
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('id, name')
          .neq('role', 'admin')
          .order('name');

      setState(() {
        _users = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat daftar user: $e')),
      );
    }
  }

  Future<void> _sendMessage() async {
    if (_titleController.text.isEmpty || _messageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Judul dan pesan harus diisi'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      if (_selectedUserId == 'all') {
        for (var user in _users) {
          await Supabase.instance.client.from('notifications_new').insert({
            'user_id': user['id'],
            'title': _titleController.text,
            'message': _messageController.text,
            'type': _messageType,
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      } else {
        await Supabase.instance.client.from('notifications_new').insert({
          'user_id': _selectedUserId,
          'title': _titleController.text,
          'message': _messageController.text,
          'type': _messageType,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesan berhasil dikirim'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim pesan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kirim Pesan ke User'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Pilih Nama User',
                      ),
                      value: _selectedUserId,
                      items: [
                        const DropdownMenuItem<String>(
                          value: 'all',
                          child: Text('Semua User'),
                        ),
                        ..._users.map<DropdownMenuItem<String>>((user) {
                          return DropdownMenuItem<String>(
                            value: user['id'] as String,
                            child: Text(user['name'] ?? 'User'),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedUserId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Jenis Pesan',
                      ),
                      value: _messageType,
                      items: const [
                        DropdownMenuItem(
                          value: 'Umum',
                          child: Text('Umum'),
                        ),
                        DropdownMenuItem(
                          value: 'Khusus',
                          child: Text('Khusus'),
                        ),
                        DropdownMenuItem(
                          value: 'Darurat',
                          child: Text('Darurat'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _messageType = value ?? 'Umum';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Judul Pesan',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        labelText: 'Pesan',
                      ),
                      maxLines: 5,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _sendMessage,
                      child: const Text('Kirim'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
