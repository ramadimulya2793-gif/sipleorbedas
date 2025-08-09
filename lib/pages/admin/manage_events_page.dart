import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/event_service.dart';

class ManageEventsPage extends StatefulWidget {
  const ManageEventsPage({super.key});

  @override
  State<ManageEventsPage> createState() => _ManageEventsPageState();
}

class _ManageEventsPageState extends State<ManageEventsPage> {
  final EventService _eventService = EventService();
  List<Map<String, dynamic>> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchEvents();
  }

  Future<void> _fetchEvents() async {
    setState(() {
      _isLoading = true;
    });
    final events = await _eventService.getEvents();
    setState(() {
      _events = events;
      _isLoading = false;
    });
  }

  Future<void> _launchURL(String urlString) async {
    if (urlString.isEmpty) return;
    if (!urlString.startsWith('http://') && !urlString.startsWith('https://')) {
      urlString = 'https://$urlString';
    }
    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka link: $urlString')),
      );
    }
  }

  void _showEventForm({Map<String, dynamic>? event}) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: event?['title']);
    final descriptionController =
        TextEditingController(text: event?['description']);
    final eventLinkController =
        TextEditingController(text: event?['event_link']);
    final registrationLinkController =
        TextEditingController(text: event?['registration_link']);
    final priceController =
        TextEditingController(text: event?['price']?.toString());

    DateTime startDate =
        event != null ? DateTime.parse(event['start_date']) : DateTime.now();
    TimeOfDay startTime = event != null
        ? TimeOfDay.fromDateTime(DateTime.parse(event['start_date']))
        : TimeOfDay.now();
    DateTime endDate =
        event != null ? DateTime.parse(event['end_date']) : DateTime.now();
    TimeOfDay endTime = event != null
        ? TimeOfDay.fromDateTime(DateTime.parse(event['end_date']))
        : TimeOfDay.now();

    bool isActive = event?['is_active'] ?? true;
    Uint8List? imageBytes;
    String? existingImageUrl = event?['image_url'];

    Future<Uint8List?> pickImage() async {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        return await pickedFile.readAsBytes();
      }
      return null;
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(event == null ? 'Tambah Event Baru' : 'Edit Event'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration:
                            const InputDecoration(labelText: 'Judul Event'),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Judul tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: descriptionController,
                        decoration:
                            const InputDecoration(labelText: 'Deskripsi'),
                        maxLines: 3,
                      ),
                      TextFormField(
                        controller: eventLinkController,
                        decoration: const InputDecoration(
                            labelText: 'Link Event (URL)'),
                        keyboardType: TextInputType.url,
                      ),
                      TextFormField(
                        controller: registrationLinkController,
                        decoration: const InputDecoration(
                            labelText: 'Link Registrasi (URL)'),
                        keyboardType: TextInputType.url,
                      ),
                      TextFormField(
                        controller: priceController,
                        decoration: const InputDecoration(
                            labelText: 'Harga (Opsional)'),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                'Mulai: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime(startDate.year, startDate.month, startDate.day, startTime.hour, startTime.minute))}'),
                          ),
                          TextButton(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: startDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: startTime,
                                );
                                if (pickedTime != null) {
                                  setState(() {
                                    startDate = DateTime(
                                        pickedDate.year,
                                        pickedDate.month,
                                        pickedDate.day,
                                        pickedTime.hour,
                                        pickedTime.minute);
                                    startTime = pickedTime;
                                  });
                                }
                              }
                            },
                            child: const Text('Pilih Tanggal & Jam'),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                'Berakhir: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime(endDate.year, endDate.month, endDate.day, endTime.hour, endTime.minute))}'),
                          ),
                          TextButton(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: endDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: endTime,
                                );
                                if (pickedTime != null) {
                                  setState(() {
                                    endDate = DateTime(
                                        pickedDate.year,
                                        pickedDate.month,
                                        pickedDate.day,
                                        pickedTime.hour,
                                        pickedTime.minute);
                                    endTime = pickedTime;
                                  });
                                }
                              }
                            },
                            child: const Text('Pilih Tanggal & Jam'),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        title: const Text('Aktif'),
                        value: isActive,
                        onChanged: (bool value) {
                          setState(() {
                            isActive = value;
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      imageBytes != null
                          ? Image.memory(imageBytes!, height: 100)
                          : (existingImageUrl != null &&
                                  existingImageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: existingImageUrl,
                                  height: 100,
                                  placeholder: (context, url) =>
                                      const CircularProgressIndicator(),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error),
                                )
                              : const Text('Tidak ada gambar dipilih')),
                      ElevatedButton(
                        onPressed: () async {
                          final pickedImage = await pickImage();
                          if (pickedImage != null) {
                            setState(() {
                              imageBytes = pickedImage;
                            });
                          }
                        },
                        child: const Text('Pilih Gambar'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(context);
                      final startDateTime = DateTime(
                          startDate.year,
                          startDate.month,
                          startDate.day,
                          startTime.hour,
                          startTime.minute);
                      final endDateTime = DateTime(endDate.year, endDate.month,
                          endDate.day, endTime.hour, endTime.minute);
                      final price = double.tryParse(priceController.text);

                      if (event == null) {
                        // Add new event
                        await _eventService.addEvent(
                          title: titleController.text,
                          description: descriptionController.text,
                          imageBytes: imageBytes,
                          startDate: startDateTime,
                          endDate: endDateTime,
                          isActive: isActive,
                          eventLink: eventLinkController.text.isEmpty
                              ? null
                              : eventLinkController.text,
                          registrationLink:
                              registrationLinkController.text.isEmpty
                                  ? null
                                  : registrationLinkController.text,
                          price: price,
                        );
                      } else {
                        // Update existing event
                        await _eventService.updateEvent(
                          id: event['id'],
                          title: titleController.text,
                          description: descriptionController.text,
                          imageBytes: imageBytes,
                          existingImageUrl: existingImageUrl,
                          startDate: startDateTime,
                          endDate: endDateTime,
                          isActive: isActive,
                          eventLink: eventLinkController.text.isEmpty
                              ? null
                              : eventLinkController.text,
                          registrationLink:
                              registrationLinkController.text.isEmpty
                                  ? null
                                  : registrationLinkController.text,
                          price: price,
                        );
                      }
                      _fetchEvents(); // Refresh list
                    }
                  },
                  child: Text(event == null ? 'Tambah' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteEvent(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: const Text('Apakah Anda yakin ingin menghapus event ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _eventService.deleteEvent(id);
      _fetchEvents(); // Refresh list
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Event'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
              ? const Center(
                  child: Text('Tidak ada event. Tambahkan event baru!'))
              : ListView.builder(
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    final event = _events[index];
                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event['title'],
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 5),
                            Text(event['description'] ?? 'Tidak ada deskripsi'),
                            const SizedBox(height: 5),
                            Text(
                                'Tanggal: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(event['start_date']))} - ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(event['end_date']))}'),
                            if (event['price'] != null)
                              Text('Harga: Rp ${event['price']}'),
                            Text(
                                'Aktif: ${event['is_active'] ? 'Ya' : 'Tidak'}'),
                            if (event['image_url'] != null &&
                                event['image_url'].isNotEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8.0),
                                child: CachedNetworkImage(
                                  imageUrl: event['image_url'],
                                  width: double.infinity,
                                  height: 150,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => const Center(
                                      child: CircularProgressIndicator()),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error, size: 50),
                                ),
                              ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (event['event_link'] != null &&
                                    event['event_link'].isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4.0),
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _launchURL(event['event_link']),
                                      child: const Text('Lihat Event'),
                                    ),
                                  ),
                                if (event['registration_link'] != null &&
                                    event['registration_link'].isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4.0),
                                    child: ElevatedButton(
                                      onPressed: () => _launchURL(
                                          event['registration_link']),
                                      child: const Text('Registrasi'),
                                    ),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _showEventForm(event: event),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => _deleteEvent(event['id']),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEventForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
