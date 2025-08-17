import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SendMessageDialog extends StatefulWidget {
  final List<Map<String, dynamic>> users;

  const SendMessageDialog({super.key, required this.users});

  @override
  State<SendMessageDialog> createState() => _SendMessageDialogState();
}

class _SendMessageDialogState extends State<SendMessageDialog> {
  String? selectedUserId = 'all';
  String messageType = 'Umum';
  final TextEditingController titleController = TextEditingController();
  final TextEditingController messageController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kirim Pesan ke User'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Pilih Nama User',
              ),
              value: selectedUserId,
              items: [
                const DropdownMenuItem(
                  value: 'all',
                  child: Text('Semua User'),
                ),
                ...widget.users.map((user) {
                  return DropdownMenuItem<String>(
                    value: user['id'],
                    child: Text(user['name'] ?? 'User'),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  selectedUserId = value;
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Jenis Pesan',
              ),
              value: messageType,
              items: const [
                DropdownMenuItem(
                  value: 'Umum',
                  child: Text('Umum'),
                ),
                DropdownMenuItem(
                  value: 'Khusus',
                  child: Text('Khusus'),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  messageType = value ?? 'Umum';
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Judul Pesan',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: messageController,
              decoration: const InputDecoration(
                labelText: 'Pesan',
              ),
              maxLines: 4,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (titleController.text.isEmpty ||
                messageController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Judul dan pesan harus diisi'),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            try {
              if (selectedUserId == 'all') {
                for (var user in widget.users) {
                  await Supabase.instance.client.from('messages').insert({
                    'user_id': user['id'],
                    'title': titleController.text,
                    'message': messageController.text,
                    'type': messageType,
                    'created_at': DateTime.now().toIso8601String(),
                  });
                }
              } else {
                await Supabase.instance.client.from('messages').insert({
                  'user_id': selectedUserId,
                  'title': titleController.text,
                  'message': messageController.text,
                  'type': messageType,
                  'created_at': DateTime.now().toIso8601String(),
                });
              }

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pesan berhasil dikirim'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
              Navigator.of(context).pop();
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengirim pesan: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
          child: const Text('Kirim'),
        ),
      ],
    );
  }
}
