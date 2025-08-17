import 'package:flutter/material.dart';
import '../../services/supabase_booking_service.dart';
import '../../services/notification_service.dart';
import '../../services/voucher_service.dart';

class VipManagementPage extends StatefulWidget {
  const VipManagementPage({super.key});

  @override
  State<VipManagementPage> createState() => _VipManagementPageState();
}

class _VipManagementPageState extends State<VipManagementPage> {
  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final NotificationService _notificationService = NotificationService();
  final VoucherService _voucherService = VoucherService();

  List<Map<String, dynamic>> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAllBookings();
  }

  Future<void> _fetchAllBookings() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final allBookings = await _bookingService.getAllBookings();
      setState(() {
        _bookings = allBookings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching bookings: $e')),
        );
      }
    }
  }

  void _showOverrideConfirmationDialog(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Override Booking'),
          content: Text(
              'Anda yakin ingin membatalkan booking atas nama ${booking['userName']} untuk memberi jalan kepada Pimpinan?\n\nPengguna akan menerima notifikasi darurat dan voucher kompensasi.'),
          actions: [
            TextButton(
              child: const Text('Batal'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Ya, Lakukan Override'),
              onPressed: () {
                Navigator.of(context).pop(); // Close the confirmation dialog
                _executeOverride(booking);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _executeOverride(Map<String, dynamic> booking) async {
    // Show a loading indicator to the admin
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Dialog(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Text("Processing Override..."),
              ],
            ),
          ),
        );
      },
    );

    try {
      final bookingId = booking['id'];
      final userId = booking['user_id'];

      // 1. Update booking status to 'Overridden'
      final bool statusUpdated = await _bookingService.updateBookingStatus(
          bookingId.toString(), 'Overridden');
      if (!statusUpdated) {
        throw Exception('Gagal memperbarui status booking.');
      }

      // 2. Create a compensation voucher
      final voucher = await _voucherService.createCompensationVoucher(
          userId: userId, bookingId: bookingId.toString());
      if (voucher == null) {
        throw Exception('Gagal membuat voucher kompensasi.');
      }

      // 3. Send the emergency notification
      await _notificationService.sendVipOverrideNotification(
        userId: userId,
        userName: booking['userName'],
        fieldName: booking['fieldName'],
        bookingDate: booking['formatted_date'],
        bookingTime: booking['formatted_time'],
      );

      // If all successful, close loading dialog and show success message
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Booking berhasil di-override. Notifikasi dan voucher telah dikirim.'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Refresh the list
      _fetchAllBookings();
    } catch (e) {
      // Close loading dialog and show error message
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal melakukan override: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VIP Management - Override Booking'),
        backgroundColor: const Color.fromARGB(255, 0, 107, 75),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bookings.isEmpty
              ? const Center(
                  child: Text(
                    'Tidak ada booking saat ini.',
                    style: TextStyle(
                        fontSize: 18,
                        color: Color.fromARGB(255, 255, 255, 255)),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SizedBox(
                    width: double.infinity,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('User Name')),
                        DataColumn(label: Text('Field Name')),
                        DataColumn(label: Text('Booking Date')),
                        DataColumn(label: Text('Time')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: _bookings.map((booking) {
                        return DataRow(
                          cells: [
                            DataCell(Text(booking['userName'] ?? 'N/A')),
                            DataCell(Text(booking['fieldName'] ?? 'N/A')),
                            DataCell(Text(booking['formatted_date'] ?? 'N/A')),
                            DataCell(Text(booking['formatted_time'] ?? 'N/A')),
                            DataCell(
                              ElevatedButton.icon(
                                icon: const Icon(Icons.warning, size: 16),
                                label: const Text('Override'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange[800],
                                ),
                                onPressed: () =>
                                    _showOverrideConfirmationDialog(booking),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
    );
  }
}
