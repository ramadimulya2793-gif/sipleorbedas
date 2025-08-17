import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/supabase_booking_service.dart';
import '../../widgets/custom_notification_widget.dart';

class VipManagementPage extends StatefulWidget {
  const VipManagementPage({super.key});

  @override
  State<VipManagementPage> createState() => _VipManagementPageState();
}

class _VipManagementPageState extends State<VipManagementPage> {
  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _activeBookings = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadActiveBookings();
  }

  Future<void> _loadActiveBookings() async {
    setState(() => _isLoading = true);
    try {
      // Load bookings tanpa join karena foreign key tidak ada
      final bookings = await _supabase
          .from('bookings')
          .select('*')
          .order('created_at', ascending: false);

      // Ambil data fields dan profiles secara terpisah untuk setiap booking
      final List<Map<String, dynamic>> bookingsWithDetails = [];

      for (final booking in bookings) {
        // Ambil data field
        Map<String, dynamic> fieldData = {'name': 'Lapangan Tidak Diketahui'};
        try {
          final fieldResponse = await _supabase
              .from('fields')
              .select('id, name, type, price')
              .eq('id', booking['field_id'])
              .single();
          fieldData = Map<String, dynamic>.from(fieldResponse);
        } catch (_) {}

        // Ambil data profile user
        Map<String, dynamic> profileData = {
          'name': 'User Tidak Diketahui',
          'email': 'Email Tidak Diketahui'
        };
        try {
          final profileResponse = await _supabase
              .from('profiles')
              .select('id, name, email')
              .eq('id', booking['user_id'])
              .single();
          profileData = Map<String, dynamic>.from(profileResponse);
        } catch (_) {}

        bookingsWithDetails.add({
          ...Map<String, dynamic>.from(booking),
          'fields': fieldData,
          'profiles': profileData,
        });
      }

      setState(() {
        _activeBookings = bookingsWithDetails;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading bookings: $e')),
      );
    }
  }

  Future<void> _overrideBooking(Map<String, dynamic> booking) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Override Booking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Booking: ${booking['fields']?['name'] ?? 'Lapangan Tidak Diketahui'}'),
            Text(
                'User: ${booking['profiles']?['name'] ?? 'User Tidak Diketahui'}'),
            Text('Tanggal: ${booking['booking_date'] ?? '-'}'),
            Text('Waktu: ${booking['time_slot'] ?? '-'}'),
            const SizedBox(height: 16),
            const Text(
              'Apakah Anda yakin ingin override booking ini untuk pimpinan?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'User akan diberikan notifikasi pembatalan dan kompensasi.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Override'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _performOverride(booking);
    }
  }

  Future<void> _performOverride(Map<String, dynamic> booking) async {
    try {
      // Update booking status with all required fields
      Map<String, dynamic> updatePayload = {
        'status': 'cancelled_override',
        'cancelled_reason': 'Override pimpinan',
        'cancelled_at': DateTime.now().toIso8601String(),
      };

      await _supabase
          .from('bookings')
          .update(updatePayload)
          .eq('id', booking['id']);

      // Send notification to user
      try {
        final response =
            await _supabase.from('public.notifications_new').insert({
          'user_id': booking['profiles']?['id'],
          'title': 'Booking Dibatalkan',
          'message':
              'Booking Anda untuk ${booking['fields']?['name']} pada ${booking['booking_date']} ${booking['time_slot']} dibatalkan karena digunakan oleh pimpinan. Silakan pilih waktu lain atau hubungi admin untuk kompensasi.',
          'type': 'info', // Gunakan nilai valid sesuai constraint tabel baru
          'created_at': DateTime.now().toIso8601String(),
          'is_read': false,
        });
        print('Notification insert response: $response');
      } catch (e, stacktrace) {
        print('Error inserting notification: $e');
        print('Stacktrace: $stacktrace');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending notification: $e')),
        );
      }

      // Show success notification
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking berhasil di-override'),
          backgroundColor: Colors.green,
        ),
      );

      // Tampilkan notifikasi custom ke pengguna
      CustomNotificationHelper.show(
        context: context,
        title: 'Booking Dibatalkan',
        message:
            'Booking Anda untuk ${booking['fields']?['name']} pada ${booking['booking_date']} ${booking['time_slot']} dibatalkan karena digunakan oleh pimpinan. Silakan pilih waktu lain atau hubungi admin untuk kompensasi.',
        backgroundColor: Colors.red.shade400,
        icon: Icons.warning_amber_rounded,
        duration: const Duration(seconds: 6),
      );

      _loadActiveBookings();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error override booking: $e')),
      );
    }
  }

  List<Map<String, dynamic>> get _filteredBookings {
    if (_searchQuery.isEmpty) return _activeBookings;

    return _activeBookings.where((booking) {
      final fieldName = booking['fields']?['name']?.toString().toLowerCase() ??
          booking['fields']?['name']?.toString().toLowerCase() ??
          '';
      final userName = booking['profiles']?['name']?.toString().toLowerCase() ??
          booking['profiles']?['name']?.toString().toLowerCase() ??
          '';
      final date = booking['booking_date']?.toString().toLowerCase() ?? '';

      return fieldName.contains(_searchQuery.toLowerCase()) ||
          userName.contains(_searchQuery.toLowerCase()) ||
          date.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  // Fungsi untuk mendapatkan warna berdasarkan status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange.shade100;
      case 'confirmed':
        return Colors.green.shade100;
      case 'completed':
        return Colors.blue.shade100;
      case 'cancelled':
      case 'cancelled_by_override':
        return Colors.red.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange.shade800;
      case 'confirmed':
        return Colors.green.shade800;
      case 'completed':
        return Colors.blue.shade800;
      case 'cancelled':
      case 'cancelled_by_override':
      case 'cancelled_override':
        return Colors.red.shade800;
      default:
        return Colors.grey.shade800;
    }
  }

  String _getStatusDisplayText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'cancelled_by_override':
        return 'Cancelled by Override';
      case 'cancelled_override':
        return 'Cancelled by Override';
      default:
        return 'Tidak Diketahui';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VIP Management'),
        backgroundColor: const Color.fromARGB(255, 0, 61, 41),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari booking...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),

          // Header Info
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gunakan fitur ini untuk override booking yang sudah dipesan user untuk keperluan pimpinan/atasan.',
                    style:
                        TextStyle(color: Colors.orange.shade800, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Booking List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredBookings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 48, color: Colors.grey),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'Tidak ada booking aktif'
                                  : 'Tidak ada booking yang sesuai',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredBookings.length,
                        itemBuilder: (context, index) {
                          final booking = _filteredBookings[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              booking['fields']?['name'] ??
                                                  'Lapangan Tidak Diketahui',
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'User: ${booking['profiles']?['name'] ?? 'User Tidak Diketahui'}',
                                              style: const TextStyle(
                                                  color: Colors.grey),
                                            ),
                                            Text(
                                              'Email: ${booking['profiles']?['email'] ?? 'Email Tidak Diketahui'}',
                                              style: const TextStyle(
                                                  color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _getStatusColor(
                                              booking['status'] ?? 'confirmed'),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          _getStatusDisplayText(
                                              booking['status'] ?? 'confirmed'),
                                          style: TextStyle(
                                            color: _getStatusTextColor(
                                                booking['status'] ??
                                                    'confirmed'),
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Tanggal: ${booking['booking_date'] ?? '-'}',
                                              style:
                                                  const TextStyle(fontSize: 14),
                                            ),
                                            Text(
                                              'Waktu: ${booking['time_slot'] ?? '-'}',
                                              style:
                                                  const TextStyle(fontSize: 14),
                                            ),
                                            Text(
                                              'Harga: ${_bookingService.formatCurrency(booking['total_price'] ?? 0)}',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: () =>
                                            _overrideBooking(booking),
                                        icon: const Icon(Icons.star, size: 16),
                                        label: const Text('Override'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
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
}
