import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_booking_service.dart';
import '../services/supabase_auth_service.dart';
import 'home_page.dart';
import 'compensation_voucher_page.dart';

class BookingHistoryPage extends StatefulWidget {
  const BookingHistoryPage({super.key});

  @override
  State<BookingHistoryPage> createState() => _BookingHistoryPageState();
}

class _BookingHistoryPageState extends State<BookingHistoryPage> {
  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final SupabaseAuthService _authService = SupabaseAuthService();

  List<Map<String, dynamic>> _userBookings = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserBookings();
  }

  Future<void> _loadUserBookings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) {
        setState(() {
          _errorMessage = 'User tidak login';
          _isLoading = false;
        });
        return;
      }

      final bookings = await _bookingService.getUserBookings(currentUser.id);

      // DEBUG: Print the raw booking data received from the service
      print('**************************************************');
      print('********** RAW BOOKINGS DATA START **********');
      print(bookings);
      print('**********  RAW BOOKINGS DATA END  **********');
      print('**************************************************');

      setState(() {
        _userBookings = bookings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal memuat data pemesanan: $e';
        _isLoading = false;
      });
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu Konfirmasi';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      case 'overridden':
        return 'Booking Di Override';
      default:
        return 'Tidak Diketahui ($status)';
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'overridden':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Widget _getPaymentMethodLogo(String? paymentMethod) {
    if (paymentMethod == null) {
      return const Icon(Icons.payment, color: Colors.grey);
    }

    switch (paymentMethod.toLowerCase()) {
      case 'bca':
        return Image.asset('assets/logo/bca.png', width: 24, height: 24);
      case 'mandiri':
        return Image.asset('assets/logo/mandiri.png', width: 24, height: 24);
      case 'bni':
        return Image.asset('assets/logo/bni.png', width: 24, height: 24);
      case 'qris':
        return Image.asset('assets/logo/qris.png', width: 24, height: 24);
      case 'dana':
        return Image.asset('assets/logo/dana.png', width: 24, height: 24);
      case 'ovo':
        return Image.asset('assets/logo/ovo.png', width: 24, height: 24);
      case 'gopay':
        return Image.asset('assets/logo/gopay.png', width: 24, height: 24);
      case 'linkaja':
        return Image.asset('assets/logo/linkaja.png', width: 24, height: 24);
      default:
        return const Icon(Icons.payment, color: Colors.grey);
    }
  }

  String _getPaymentMethodDisplayName(String? paymentMethod) {
    if (paymentMethod == null) return 'Tidak Diketahui';

    switch (paymentMethod.toLowerCase()) {
      case 'bca':
        return 'BCA';
      case 'mandiri':
        return 'Mandiri';
      case 'bni':
        return 'BNI';
      case 'qris':
        return 'QRIS';
      case 'dana':
        return 'DANA';
      case 'ovo':
        return 'OVO';
      case 'gopay':
        return 'GoPay';
      case 'linkaja':
        return 'LinkAja';
      default:
        return paymentMethod;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  String _formatTime(String timeString) {
    if (timeString.isEmpty) {
      return 'Tidak Diketahui';
    }

    if (timeString.contains('.')) {
      return timeString.replaceAll('.', ':');
    }

    try {
      final time = DateTime.parse('2024-01-01T$timeString');
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timeString;
    }
  }

  void _showReviewDialog(Map<String, dynamic> booking) {
    double rating = 0;
    String review = '';
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.star, color: Colors.amber),
                  SizedBox(width: 8),
                  Text('Review Lapangan'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bagaimana pengalaman Anda menggunakan ${booking['field_name'] ?? 'lapangan'}?',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Rating:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              rating = index + 1;
                            });
                          },
                          child: Icon(
                            index < rating ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 32,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Ulasan:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Bagikan pengalaman Anda...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (value) {
                        review = value;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () {
                          Navigator.of(context).pop();
                        },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting || rating == 0
                      ? null
                      : () async {
                          setState(() {
                            isSubmitting = true;
                          });
                          try {
                            await _submitReview(booking, rating, review);
                            Navigator.of(context).pop();
                            _loadUserBookings();
                            HomePage.refreshBookingCount();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Review berhasil dikirim!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            setState(() {
                              isSubmitting = false;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal mengirim review: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Kirim Review'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool> _hasUserReviewed(String bookingId, String fieldId) async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) return false;
      final response = await Supabase.instance.client
          .from('reviews')
          .select('id')
          .eq('booking_id', bookingId)
          .eq('user_id', currentUser.id);
      return (response as List).isNotEmpty;
    } catch (e) {
      print('❌ Error checking review status: $e');
      return false;
    }
  }

  Future<void> _submitReview(
      Map<String, dynamic> booking, double rating, String review) async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) {
        throw Exception('User tidak login');
      }

      final intRating = rating.toInt();
      final reviewData = {
        'user_id': currentUser.id,
        'field_id': booking['field_id'],
        'booking_id': booking['id'],
        'rating': intRating,
        'review': review,
        'created_at': DateTime.now().toIso8601String(),
      };

      await Supabase.instance.client.from('reviews').insert(reviewData);
    } catch (e) {
      print('❌ Error submitting review: $e');
      rethrow;
    }
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadedDocuments(Map<String, dynamic> booking) {
    final documents = booking['booking_documents'] as List<dynamic>?;

    if (documents == null || documents.isEmpty) {
      return const SizedBox.shrink(); // Return empty space if no documents
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(
            'Dokumen Terunggah:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ...documents.map((doc) {
          final fileName = doc['document_name'] ?? 'Nama file tidak diketahui';
          return Padding(
            padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
            child: Row(
              children: [
                Icon(Icons.description_outlined, size: 16, color: Colors.grey[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fileName,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.black,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.yellow,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.receipt_long,
                    color: Colors.yellow,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Riwayat Pemesanan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _loadUserBookings,
                    icon: const Icon(
                      Icons.refresh,
                      color: Colors.yellow,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Colors.black,
                      ),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _errorMessage!,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _loadUserBookings,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        )
                      : _userBookings.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Belum ada pemesanan',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Pemesanan Anda akan muncul di sini',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[500],
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadUserBookings,
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _userBookings.length,
                                itemBuilder: (context, index) {
                                  final booking = _userBookings[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  booking['field_name'] ??
                                                      'Lapangan Tidak Diketahui',
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _getStatusColor(
                                                      booking['status'] ??
                                                          'pending'),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  _getStatusText(
                                                      booking['status'] ??
                                                          'pending'),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          _buildDetailRow(
                                            Icons.calendar_today,
                                            'Tanggal',
                                            _formatDate(
                                                booking['booking_date'] ?? ''),
                                          ),
                                          const SizedBox(height: 8),
                                          _buildDetailRow(
                                            Icons.access_time,
                                            'Waktu',
                                            _formatTime(
                                                booking['time_slot'] ?? ''),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Icon(Icons.payment,
                                                  color: Colors.grey.shade600),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Metode Pembayaran:',
                                                style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const Spacer(),
                                              _getPaymentMethodLogo(
                                                  booking['payment_method']),
                                              const SizedBox(width: 8),
                                              Text(
                                                _getPaymentMethodDisplayName(
                                                    booking['payment_method']),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          _buildDetailRow(
                                            Icons.attach_money,
                                            'Total Bayar',
                                            _bookingService.formatCurrency(
                                                booking['field_price'] ??
                                                    booking['total_price']),
                                          ),
                                          const SizedBox(height: 12),
                                          _buildUploadedDocuments(booking),
                                          const SizedBox(height: 16),
                                          if (booking['status'] ==
                                                  'confirmed' ||
                                              booking['status'] == 'pending')
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Tooltip(
                                                    message: booking[
                                                                'status'] ==
                                                            'pending'
                                                        ? 'E-Tiket akan tersedia setelah booking dikonfirmasi'
                                                        : 'Lihat E-Tiket',
                                                    child: ElevatedButton.icon(
                                                      onPressed:
                                                          booking['status'] ==
                                                                  'confirmed'
                                                              ? () {
                                                                  final eTiketData =
                                                                      {
                                                                    'field': {
                                                                      'name': booking[
                                                                              'field_name'] ??
                                                                          'Lapangan Tidak Diketahui',
                                                                      'venue':
                                                                          'Sipelor Bedas',
                                                                      'type': booking[
                                                                              'field_type'] ??
                                                                          'Unknown',
                                                                      'price':
                                                                          booking['field_price'] ??
                                                                              0.0,
                                                                    },
                                                                    'selectedDate':
                                                                        booking[
                                                                            'booking_date'],
                                                                    'selectedTime':
                                                                        booking[
                                                                            'time_slot'],
                                                                    'selectedPaymentMethod':
                                                                        booking[
                                                                            'payment_method'],
                                                                    'totalPrice': booking[
                                                                            'field_price'] ??
                                                                        booking[
                                                                            'total_price'],
                                                                    'status':
                                                                        booking[
                                                                            'status'],
                                                                    'bookingId':
                                                                        booking[
                                                                            'id'],
                                                                    'userId':
                                                                        booking[
                                                                            'user_id'],
                                                                  };
                                                                  Navigator
                                                                      .pushNamed(
                                                                    context,
                                                                    '/e-tiket',
                                                                    arguments:
                                                                        eTiketData,
                                                                  );
                                                                }
                                                              : null,
                                                      icon: const Icon(
                                                          Icons.qr_code,
                                                          size: 18),
                                                      label: Text(booking[
                                                                  'status'] ==
                                                              'confirmed'
                                                          ? 'Lihat E-Tiket'
                                                          : 'Menunggu Konfirmasi'),
                                                      style: ElevatedButton
                                                          .styleFrom(
                                                        backgroundColor:
                                                            booking['status'] ==
                                                                    'confirmed'
                                                                ? Colors.green
                                                                : Colors.orange
                                                                    .withOpacity(
                                                                        0.6),
                                                        foregroundColor:
                                                            Colors.white,
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 12),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            )
                                          else if (booking['status'] ==
                                              'completed')
                                            FutureBuilder<bool>(
                                              future: _hasUserReviewed(
                                                  booking['id'].toString(),
                                                  booking['field_id']
                                                      .toString()),
                                              builder: (context, snapshot) {
                                                if (snapshot.connectionState ==
                                                    ConnectionState.waiting) {
                                                  return Row(
                                                    children: [
                                                      Expanded(
                                                        child:
                                                            ElevatedButton.icon(
                                                          onPressed: null,
                                                          icon: const SizedBox(
                                                            width: 16,
                                                            height: 16,
                                                            child:
                                                                CircularProgressIndicator(
                                                                    strokeWidth:
                                                                        2),
                                                          ),
                                                          label: const Text(
                                                              'Loading...'),
                                                          style: ElevatedButton
                                                              .styleFrom(
                                                            backgroundColor:
                                                                Colors.grey,
                                                            foregroundColor:
                                                                Colors.white,
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    vertical:
                                                                        12),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  );
                                                }
                                                final hasReviewed =
                                                    snapshot.data ?? false;
                                                return hasReviewed
                                                    ? const SizedBox.shrink()
                                                    : Row(
                                                        children: [
                                                          Expanded(
                                                            child:
                                                                ElevatedButton
                                                                    .icon(
                                                              onPressed: () {
                                                                _showReviewDialog(
                                                                    booking);
                                                              },
                                                              icon: const Icon(
                                                                  Icons.star,
                                                                  size: 18),
                                                              label: const Text(
                                                                  'Berikan Review'),
                                                              style:
                                                                  ElevatedButton
                                                                      .styleFrom(
                                                                backgroundColor:
                                                                    Colors
                                                                        .amber,
                                                                foregroundColor:
                                                                    Colors
                                                                        .white,
                                                                padding:
                                                                    const EdgeInsets
                                                                        .symmetric(
                                                                        vertical:
                                                                            12),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      );
                                              },
                                            )
                                          else if (booking['status'] != null &&
                                              booking['status']
                                                      .toString()
                                                      .toLowerCase() ==
                                                  'overridden' &&
                                              (booking[
                                                      'has_compensation_voucher'] ??
                                                  false))
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    onPressed: () {
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (context) =>
                                                              CompensationVoucherPage(
                                                                  userId: booking[
                                                                      'user_id']),
                                                        ),
                                                      );
                                                    },
                                                    icon: const Icon(
                                                        Icons.card_giftcard,
                                                        size: 18),
                                                    label: const Text(
                                                        'Voucher Kompensasi Pimpinan'),
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          Colors.purple,
                                                      foregroundColor:
                                                          Colors.white,
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          vertical: 12),
                                                    ),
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
            ),
          ],
        ),
      ),
    );
  }
}
