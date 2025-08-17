import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../services/supabase_booking_service.dart';
import '../services/supabase_auth_service.dart';
import '../services/document_service.dart'; // Added import
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin/admin_dashboard_page.dart';
import 'home_page.dart';

class KonfirmasiPembayaranPage extends StatefulWidget {
  final Map<String, dynamic> bookingData;

  const KonfirmasiPembayaranPage({
    super.key,
    required this.bookingData,
  });

  @override
  State<KonfirmasiPembayaranPage> createState() =>
      _KonfirmasiPembayaranPageState();
}

class _KonfirmasiPembayaranPageState extends State<KonfirmasiPembayaranPage> {
  late DateTime _deadline;
  late Timer _timer;
  int _hours = 0;
  int _minutes = 0;
  int _seconds = 0;
  String? _selectedPaymentMethod;
  String _qrCodeData = '';
  bool _isProcessingPayment = false;
  bool _isCreatingBooking =
      false; // Add this to prevent multiple booking creation

  final DocumentService _documentService = DocumentService(); // Added service instance

  // Upload bukti pembayaran
  String? _uploadedImageUrl;
  bool _isUploading = false;
  String? _uploadError;

  String _formatPriceWithDots(dynamic price) {
    if (price == null) return 'Rp 0';

    double numericPrice;
    if (price is String) {
      String cleanPrice = price.replaceAll(RegExp(r'Rp\.?\s*'), '');
      cleanPrice = cleanPrice.replaceAll('.', '');
      cleanPrice = cleanPrice.replaceAll(RegExp(r'[^0-9]'), '');
      numericPrice = double.tryParse(cleanPrice) ?? 0;
    } else if (price is int) {
      numericPrice = price.toDouble();
    } else if (price is double) {
      numericPrice = price;
    } else {
      numericPrice = 0;
    }

    String formatted = numericPrice.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );

    return 'Rp $formatted';
  }

  @override
  void initState() {
    super.initState();
    _deadline = DateTime.now().add(const Duration(hours: 2));
    _updateTimer();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTimer();
    });

    _selectedPaymentMethod =
        widget.bookingData['selectedPaymentMethod'] ?? 'bni';

    _generateQRCodeData();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _updateTimer() {
    if (!mounted) return;

    final now = DateTime.now();
    final difference = _deadline.difference(now);

    if (difference.isNegative) {
      if (mounted) {
        setState(() {
          _hours = 0;
          _minutes = 0;
          _seconds = 0;
        });
      }
      _timer.cancel();
    } else {
      if (mounted) {
        setState(() {
          _hours = difference.inHours;
          _minutes = difference.inMinutes % 60;
          _seconds = difference.inSeconds % 60;
        });
      }
    }
  }

  String _getFormattedDateTime() {
    final selectedDate = widget.bookingData['selectedDate'] as DateTime?;
    final selectedTime = widget.bookingData['selectedTime'] as String?;

    if (selectedDate != null && selectedTime != null) {
      final days = [
        'Minggu',
        'Senin',
        'Selasa',
        'Rabu',
        'Kamis',
        'Jumat',
        'Sabtu'
      ];
      final months = [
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

      final dayName = days[selectedDate.weekday - 1];
      final day = selectedDate.day;
      final month = months[selectedDate.month - 1];
      final year = selectedDate.year;

      return '$dayName, $day $month $year • $selectedTime';
    }
    return 'Tanggal dan waktu tidak tersedia';
  }

  void _generateQRCodeData() {
    if (!mounted) return;

    final bookingId = 'BK${DateTime.now().millisecondsSinceEpoch}';
    final amount = widget.bookingData['totalPrice'] ?? 0;

    final qrData = {
      'bookingId': bookingId,
      'amount': amount,
      'paymentMethod': _selectedPaymentMethod,
      'timestamp': DateTime.now().toIso8601String(),
    };

    if (mounted) {
      setState(() {
        _qrCodeData = jsonEncode(qrData);
      });
    }
  }

  Future<void> _pickBuktiPembayaran() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowMultiple: false,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.single;

        if (pickedFile.size > 5 * 1024 * 1024) {
          setState(() {
            _uploadError = 'Ukuran file terlalu besar. Maksimal 5MB.';
          });
          return;
        }

        await _uploadFileToSupabase(pickedFile);
      }
    } catch (e) {
      setState(() {
        _uploadError = 'Gagal memilih file: $e';
      });
    }
  }

  Future<void> _uploadFileToSupabase(PlatformFile pickedFile) async {
    try {
      setState(() {
        _isUploading = true;
        _uploadError = null;
      });

      final fileName =
          'bukti_pembayaran_${DateTime.now().millisecondsSinceEpoch}.jpg';

      await Supabase.instance.client.storage
          .from('payment-proofs')
          .uploadBinary(fileName, pickedFile.bytes!);

      final imageUrl = Supabase.instance.client.storage
          .from('payment-proofs')
          .getPublicUrl(fileName);

      setState(() {
        _uploadedImageUrl = imageUrl;
        _isUploading = false;
      });
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadError = 'Gagal mengupload file: $e';
      });
    }
  }

  Future<void> _saveBuktiPembayaranToDatabase(
      String imageUrl, String bookingId) async {
    try {
      await Supabase.instance.client.from('bookings').update({
        'bukti_pembayaran_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', bookingId);
    } catch (e) {
      print('Error saving payment proof to database: $e');
    }
  }

  Future<Map<String, dynamic>?> _checkExistingBooking() async {
    try {
      final authService = SupabaseAuthService();
      final userId = authService.currentUser?.id;

      if (userId == null) return null;

      final field = widget.bookingData['field'] as Map<String, dynamic>? ?? {};
      final selectedDate = widget.bookingData['selectedDate'] as DateTime?;
      final selectedTime = widget.bookingData['selectedTime'] as String?;

      if (selectedDate == null || selectedTime == null) return null;

      String fieldId = field['id']?.toString() ?? '';
      if (fieldId.isEmpty) {
        final fieldName = field['name']?.toString() ?? '';
        if (fieldName.contains('Training Soccer')) {
          fieldId = '5e41eea0-aef3-4112-9152-33a712078393';
        } else if (fieldName.contains('SJH')) {
          fieldId = 'c8f9d1a2-e4b5-4c6d-8e7f-9a0b1c2d3e4f';
        } else if (fieldName.contains('Gedung Indoor') ||
            fieldName.contains('Gd. Gymnasium')) {
          fieldId = 'b646369d-c6cd-4f97-ae14-1d9e74204bb6';
        } else {
          fieldId = 'b646369d-c6cd-4f97-ae14-1d9e74204bb6';
        }
      }

      final existingBooking = await Supabase.instance.client
          .from('bookings')
          .select('*')
          .eq('user_id', userId)
          .eq('field_id', fieldId)
          .eq('booking_date', selectedDate.toIso8601String().split('T')[0])
          .eq('time_slot', selectedTime)
          .maybeSingle();

      return existingBooking;
    } catch (e) {
      return null;
    }
  }

  Future<void> _showExistingBookingDialog(
      Map<String, dynamic> existingBooking) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Booking Sudah Ada'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Anda sudah memiliki booking untuk:'),
              const SizedBox(height: 8),
              Text('Lapangan: ${widget.bookingData['field']['name']}'),
              Text(
                  'Tanggal: ${widget.bookingData['selectedDate'].toString().split(' ')[0]}'),
              Text('Waktu: ${widget.bookingData['selectedTime']}'),
              Text('Status: ${existingBooking['status']}'),
              const SizedBox(height: 16),
              const Text(
                  'Silakan pilih waktu lain atau cek riwayat booking Anda.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Kembali'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushReplacementNamed('/home');
              },
              child: const Text('Lihat Riwayat'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showPaymentSuccessDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Pembayaran Berhasil!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pembayaran Anda telah berhasil diproses.',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Silakan konfirmasi kepada admin untuk verifikasi lebih lanjut.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              SizedBox(height: 8),
              Text(
                'Anda akan diarahkan ke Beranda setelah klik Lanjutkan.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              SizedBox(height: 8),
              Text(
                'Terima kasih telah menggunakan layanan kami!',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Lanjutkan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _processPayment() async {
    if (_isCreatingBooking || _isProcessingPayment) {
      return;
    }

    if (_uploadedImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan upload bukti pembayaran terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final existingBooking = await _checkExistingBooking();
    if (existingBooking != null) {
      if (mounted) {
        await _showExistingBookingDialog(existingBooking);
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isProcessingPayment = true;
        _isCreatingBooking = true;
      });
    }

    try {
      final bookingService = SupabaseBookingService();
      final authService = SupabaseAuthService();
      final field = widget.bookingData['field'] as Map<String, dynamic>? ?? {};
      final selectedDate = widget.bookingData['selectedDate'] as DateTime?;
      final selectedTime = widget.bookingData['selectedTime'] as String?;
      final totalPrice = widget.bookingData['totalPrice'] ?? 15000000.0;
      final userId = authService.currentUser?.id;

      if (userId != null && selectedDate != null && selectedTime != null) {
        String fieldId = field['id']?.toString() ?? '';
        if (fieldId.isEmpty) {
          final fieldName = field['name']?.toString() ?? '';
          if (fieldName.contains('Training Soccer')) {
            fieldId = '5e41eea0-aef3-4112-9152-33a712078393';
          } else if (fieldName.contains('SJH')) {
            fieldId = 'c8f9d1a2-e4b5-4c6d-8e7f-9a0b1c2d3e4f';
          } else if (fieldName.contains('Gedung Indoor') ||
              fieldName.contains('Gd. Gymnasium')) {
            fieldId = 'b646369d-c6cd-4f97-ae14-1d9e74204bb6';
          } else {
            fieldId = 'b646369d-c6cd-4f97-ae14-1d9e74204bb6';
          }
        }

        double finalPrice = 15000000.0;
        if (totalPrice is num) {
          finalPrice = totalPrice.toDouble();
        } else if (totalPrice is String) {
          String priceStr = totalPrice.toString().replaceAll(RegExp(r'[^0-9]'), '');
          if (priceStr.isNotEmpty) {
            finalPrice = double.tryParse(priceStr) ?? 15000000.0;
          }
        }

        final bookingResult = await bookingService.createBooking(
          fieldId: fieldId,
          userId: userId,
          bookingDate: selectedDate,
          timeSlot: selectedTime,
          paymentMethod: _selectedPaymentMethod ?? 'Tidak Diketahui',
          totalPrice: finalPrice,
        );

        if (bookingResult != null) {
          if (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty) {
            await _saveBuktiPembayaranToDatabase(
                _uploadedImageUrl!, bookingResult['id']);
          }

          // --- Start of Fix ---
          final List<dynamic>? docUrlsDynamic = widget.bookingData['documentUrls'];
          if (docUrlsDynamic != null && docUrlsDynamic.isNotEmpty) {
            final List<String> documentUrls = docUrlsDynamic.cast<String>();
            try {
              final documentNames = documentUrls.map((url) {
                try {
                  return Uri.decodeComponent(url.split('/').last.split('?').first);
                } catch (e) {
                  return 'dokumen_rekomendasi_${DateTime.now().millisecondsSinceEpoch}';
                }
              }).toList();

              await _documentService.saveBookingDocuments(
                bookingResult['id'],
                documentUrls,
                documentNames,
              );
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal menyimpan dokumen rekomendasi: $e'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            }
          }
          // --- End of Fix ---

          try {
            await AdminDashboardPage.refreshDashboardFromOutside();
          } catch (e) {
            print('Could not refresh admin dashboard: $e');
          }

          try {
            HomePage.refreshBookingCount();
          } catch (e) {
            print('Could not refresh home page booking count: $e');
          }

          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            await _showPaymentSuccessDialog();
            Navigator.of(context).pushReplacementNamed('/home');
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Gagal membuat booking di database'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data booking tidak lengkap'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memproses pembayaran: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingPayment = false;
          _isCreatingBooking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.bookingData['field'] as Map<String, dynamic>? ?? {};
    final totalPrice = widget.bookingData['totalPrice'] ?? 15000000.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konfirmasi Pembayaran'),
        backgroundColor: const Color(0xFF09FF00),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ringkasan Booking',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            field['image'] ?? 'assets/images/gdindoor.jpg',
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/images/gdindoor.jpg',
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                              );
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                field['name'] ?? 'Lapangan',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _getFormattedDateTime(),
                                style: const TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatPriceWithDots(totalPrice),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color.fromARGB(255, 0, 0, 0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Metode Pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Builder(
                            builder: (context) {
                              final paymentMethod =
                                  (_selectedPaymentMethod ?? 'bni')
                                      .toLowerCase();
                              final logoPath = 'assets/logo/$paymentMethod.png';

                              return Image.asset(
                                logoPath,
                                width: 40,
                                height: 40,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.payment,
                                      color: Colors.grey.shade600,
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(width: 12),
                          Text(
                            (_selectedPaymentMethod ?? 'bni').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QR Code Pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  spreadRadius: 1,
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: QrImageView(
                              data: _qrCodeData,
                              version: QrVersions.auto,
                              size: 200.0,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Upload Bukti Pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    GestureDetector(
                      onTap: _uploadedImageUrl == null && !_isUploading
                          ? _pickBuktiPembayaran
                          : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _uploadedImageUrl != null
                                ? Colors.green
                                : Colors.grey.shade300,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          color: _uploadedImageUrl != null
                              ? Colors.green.withOpacity(0.1)
                              : Colors.grey.shade50,
                        ),
                        child: Column(
                          children: [
                            if (_uploadedImageUrl != null) ...[
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.green, width: 2),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    _uploadedImageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: Colors.grey.shade200,
                                        child: const Icon(
                                          Icons.image,
                                          size: 50,
                                          color: Colors.grey,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Bukti pembayaran berhasil diupload',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ] else ...[
                              Icon(
                                Icons.cloud_upload_outlined,
                                size: 48,
                                color: _isUploading ? Colors.grey : Colors.blue,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _isUploading
                                    ? 'Mengupload...'
                                    : 'Klik untuk upload bukti pembayaran',
                                style: TextStyle(
                                  fontSize: 16,
                                  color:
                                      _isUploading ? Colors.grey : Colors.blue,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Format: JPG, PNG (Max 5MB)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (_uploadedImageUrl == null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isUploading ? null : _pickBuktiPembayaran,
                          icon: _isUploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.upload_file),
                          label: Text(_isUploading
                              ? 'Mengupload...'
                              : 'Upload Bukti Pembayaran'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 2,
                          ),
                        ),
                      ),

                    if (_uploadError != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _uploadError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Batas Waktu Pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _hours == 0 && _minutes < 5
                              ? Colors.red.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _hours == 0 && _minutes < 5
                                ? Colors.red.shade200
                                : Colors.orange.shade200,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildTimeUnit(_hours, 'Jam'),
                            const Text(' : ', style: TextStyle(fontSize: 24)),
                            _buildTimeUnit(_minutes, 'Menit'),
                            const Text(' : ', style: TextStyle(fontSize: 24)),
                            _buildTimeUnit(_seconds, 'Detik'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_isProcessingPayment || _uploadedImageUrl == null)
                    ? null
                    : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _uploadedImageUrl == null
                      ? Colors.grey
                      : const Color(0xFF09FF00),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isProcessingPayment
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        _uploadedImageUrl == null
                            ? 'Upload Bukti Pembayaran Terlebih Dahulu'
                            : 'Konfirmasi Pembayaran',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeUnit(int value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            value.toString().padLeft(2, '0'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}