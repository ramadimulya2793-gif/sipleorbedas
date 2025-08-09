import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../services/supabase_booking_service.dart';
import '../services/supabase_auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin/admin_dashboard_page.dart'; // Fixed import path
import 'home_page.dart'; // Add import for HomePage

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
    // Set deadline 2 jam dari sekarang
    _deadline = DateTime.now().add(const Duration(hours: 2));
    _updateTimer();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTimer();
    });

    // Ambil metode pembayaran dari data booking
    _selectedPaymentMethod =
        widget.bookingData['selectedPaymentMethod'] ?? 'bni';

    // Generate QR code data untuk pembayaran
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

  // Pick file menggunakan file_picker
  Future<void> _pickBuktiPembayaran() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowMultiple: false,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
        withData: true, // Penting untuk web platform
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.single;

        // Validasi ukuran file (max 5MB)
        if (pickedFile.size > 5 * 1024 * 1024) {
          // 5MB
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
      print('❌ Error picking file: $e');
    }
  }

  // Upload file ke Supabase Storage
  Future<void> _uploadFileToSupabase(PlatformFile pickedFile) async {
    try {
      setState(() {
        _isUploading = true;
        _uploadError = null;
      });

      final fileName =
          'bukti_pembayaran_${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Upload ke Supabase Storage menggunakan bytes untuk web compatibility
      await Supabase.instance.client.storage
          .from('payment-proofs')
          .uploadBinary(fileName, pickedFile.bytes!);

      // Dapatkan public URL
      final imageUrl = Supabase.instance.client.storage
          .from('payment-proofs')
          .getPublicUrl(fileName);

      setState(() {
        _uploadedImageUrl = imageUrl;
        _isUploading = false;
      });

      // Simpan URL untuk digunakan nanti setelah booking dibuat
      setState(() {
        _uploadedImageUrl = imageUrl;
        _isUploading = false;
      });

      print('✅ Bukti pembayaran uploaded: $imageUrl');
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadError = 'Gagal mengupload file: $e';
      });
      print('❌ Error uploading to Supabase: $e');
    }
  }

  // Simpan URL bukti pembayaran ke database
  Future<void> _saveBuktiPembayaranToDatabase(
      String imageUrl, String bookingId) async {
    try {
      await Supabase.instance.client.from('bookings').update({
        'bukti_pembayaran_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', bookingId);

      print(
          '✅ Bukti pembayaran disimpan ke database untuk booking ID: $bookingId');
    } catch (e) {
      print('❌ Error menyimpan ke database: $e');
    }
  }

  // Cek apakah booking sudah ada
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
        // Gunakan field ID default berdasarkan nama field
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

      if (existingBooking != null) {
        print('⚠️ Found existing booking: $existingBooking');
        return existingBooking;
      }

      return null;
    } catch (e) {
      print('❌ Error checking existing booking: $e');
      return null;
    }
  }

  // Tampilkan dialog konfirmasi jika booking sudah ada
  Future<void> _showExistingBookingDialog(
      Map<String, dynamic> existingBooking) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('⚠️ Booking Sudah Ada'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Anda sudah memiliki booking untuk:'),
              const SizedBox(height: 8),
              Text('• Lapangan: ${widget.bookingData['field']['name']}'),
              Text(
                  '• Tanggal: ${widget.bookingData['selectedDate'].toString().split(' ')[0]}'),
              Text('• Waktu: ${widget.bookingData['selectedTime']}'),
              Text('• Status: ${existingBooking['status']}'),
              const SizedBox(height: 16),
              const Text(
                  'Silakan pilih waktu lain atau cek riwayat booking Anda.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // Kembali ke halaman sebelumnya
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

  double _getActualPrice(dynamic price) {
    if (price == null) return 350000000.0;

    if (price is num) {
      return price.toDouble();
    } else if (price is String) {
      String cleanPrice = price.replaceAll(RegExp(r'Rp\.?\s*'), '');
      cleanPrice = cleanPrice.replaceAll('.', '');
      cleanPrice = cleanPrice.replaceAll(RegExp(r'[^0-9]'), '');
      return double.tryParse(cleanPrice) ?? 350000000.0;
    } else {
      return 350000000.0;
    }
  }

  // Show payment success dialog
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
                  color: Colors.green.withValues(alpha: 0.1),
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
    // Prevent multiple booking creation with stricter check
    if (_isCreatingBooking || _isProcessingPayment) {
      print(
          '⚠️ Payment processing already in progress, ignoring duplicate request');
      return;
    }

    // Cek apakah bukti pembayaran sudah diupload
    if (_uploadedImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan upload bukti pembayaran terlebih dahulu'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Cek apakah booking sudah ada
    final existingBooking = await _checkExistingBooking();
    if (existingBooking != null) {
      print('⚠️ Booking already exists, showing dialog to user');

      if (mounted) {
        await _showExistingBookingDialog(existingBooking);
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isProcessingPayment = true;
        _isCreatingBooking = true; // Set flag to prevent multiple requests
      });
    }

    print('🔍 DEBUG _processPayment START:');
    print('  - Complete booking data: ${widget.bookingData}');
    print('  - Booking data keys: ${widget.bookingData.keys.toList()}');

    try {
      // Simulate payment processing
      await Future.delayed(const Duration(seconds: 3));

      // Add booking to Supabase
      final bookingService = SupabaseBookingService();
      final authService = SupabaseAuthService();
      final field = widget.bookingData['field'] as Map<String, dynamic>? ?? {};
      final selectedDate = widget.bookingData['selectedDate'] as DateTime?;
      final selectedTime = widget.bookingData['selectedTime'] as String?;
      final totalPrice = widget.bookingData['totalPrice'] ??
          15000000.0; // Default 15 juta sesuai rekomendasi

      print('🔍 DEBUG KONFIRMASI PEMBAYARAN:');
      print('  - Field data: $field');
      print('  - Field keys: ${field.keys.toList()}');
      print('  - Field ID: ${field['id']}');
      print('  - Field ID type: ${field['id']?.runtimeType}');
      print('  - Field ID is null: ${field['id'] == null}');
      print('  - Field ID is empty: ${field['id']?.toString().isEmpty}');
      print('  - Field name: ${field['name']}');
      print('  - Field type: ${field['type']}');
      print('  - Field price: ${field['price']}');
      print('  - Selected date: $selectedDate');
      print('  - Selected time: $selectedTime');
      print('  - Total price: $totalPrice');
      print('  - Total price type: ${totalPrice.runtimeType}');

      // Get current user ID
      final userId = authService.currentUser?.id;
      print('🔍 Current user ID for booking: $userId');
      print('🔍 User email: ${authService.currentUser?.email}');

      if (userId != null && selectedDate != null && selectedTime != null) {
        print('📝 Creating booking in Supabase...');
        print('  - Field ID: ${field['id']}');
        print('  - User ID: $userId');
        print('  - Date: $selectedDate');
        print('  - Time: $selectedTime');
        print('  - Price: $totalPrice');

        // Test Supabase connection first
        try {
          final client = Supabase.instance.client;
          print('🔍 Testing Supabase connection...');

          // Test if we can read from bookings table
          final testResponse =
              await client.from('bookings').select('count').limit(1);
          print('✅ Can read from bookings table: $testResponse');
        } catch (e) {
          print('❌ Supabase connection test failed: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Database connection failed: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        try {
          // Get field ID with fallback
          String fieldId = field['id']?.toString() ?? '';
          if (fieldId.isEmpty) {
            print('❌ Field ID is empty, trying alternative keys...');
            fieldId = field['field_id']?.toString() ??
                field['fieldId']?.toString() ??
                '';
          }

          print('🔍 Final field ID: $fieldId');
          print('🔍 Field ID is empty: ${fieldId.isEmpty}');

          // If field ID is still empty, try to get it from database by field name
          if (fieldId.isEmpty) {
            print(
                '⚠️ Field ID is empty, trying to get from database by field name');
            try {
              final fieldName = field['name']?.toString() ?? '';
              if (fieldName.isNotEmpty) {
                final validFieldId =
                    await bookingService.getValidFieldId(fieldName);
                if (validFieldId != null) {
                  fieldId = validFieldId;
                  print('✅ Found valid field ID from database: $fieldId');
                } else {
                  print('❌ No field found with name: $fieldName');
                }
              }
            } catch (e) {
              print('❌ Error getting field ID from database: $e');
            }
          }

          // If field ID is still empty, use a valid field ID based on field name
          if (fieldId.isEmpty) {
            print('⚠️ Using field ID based on field name');
            final fieldName = field['name']?.toString() ?? '';
            if (fieldName.contains('Training Soccer')) {
              fieldId = '5e41eea0-aef3-4112-9152-33a712078393';
            } else if (fieldName.contains('SJH')) {
              fieldId = 'c8f9d1a2-e4b5-4c6d-8e7f-9a0b1c2d3e4f';
            } else if (fieldName.contains('Gedung Indoor') ||
                fieldName.contains('Gd. Gymnasium')) {
              fieldId = 'b646369d-c6cd-4f97-ae14-1d9e74204bb6';
            } else {
              fieldId =
                  'b646369d-c6cd-4f97-ae14-1d9e74204bb6'; // Default to Gedung Indoor
            }
            print('✅ Using field ID: $fieldId for field: $fieldName');
          }

          print('🔍 Final processed field ID: $fieldId');

          print('📝 Creating booking with data:');
          print('  - Field ID: $fieldId');
          print('  - User ID: $userId');
          print('  - Date: ${selectedDate.toIso8601String().split('T')[0]}');
          print('  - Time: $selectedTime');
          print(
              '  - Payment Method: ${_selectedPaymentMethod ?? 'Tidak Diketahui'}');
          print('  - Price: $totalPrice (type: ${totalPrice.runtimeType})');

          // Use simple price conversion
          double finalPrice = 15000000.0; // Default 15 juta sesuai rekomendasi
          if (totalPrice is num) {
            finalPrice = totalPrice.toDouble();
          } else if (totalPrice is String) {
            // Parse string price
            String priceStr = totalPrice.toString();
            priceStr = priceStr.replaceAll(RegExp(r'Rp\.?\s*'), '');
            priceStr = priceStr.replaceAll('.', ''); // Hapus titik ribuan
            priceStr = priceStr.replaceAll(RegExp(r'[^0-9]'), '');

            if (priceStr.isNotEmpty) {
              finalPrice = double.tryParse(priceStr) ?? 15000000.0;
            }
          }

          print('  - Final Price: $finalPrice');

          print('🔍 About to call createBooking with:');
          print('  - fieldId: $fieldId (${fieldId.runtimeType})');
          print('  - userId: $userId (${userId.runtimeType})');
          print('  - bookingDate: $selectedDate (${selectedDate.runtimeType})');
          print('  - timeSlot: $selectedTime (${selectedTime.runtimeType})');
          print(
              '  - paymentMethod: ${_selectedPaymentMethod ?? 'Tidak Diketahui'}');
          print('  - totalPrice: $finalPrice (${finalPrice.runtimeType})');

          final bookingResult = await bookingService.createBooking(
            fieldId: fieldId,
            userId: userId,
            bookingDate: selectedDate,
            timeSlot: selectedTime,
            paymentMethod: _selectedPaymentMethod ??
                'Tidak Diketahui', // Gunakan payment method yang sebenarnya
            totalPrice: finalPrice,
          );

          print('📊 Booking result: $bookingResult');
          print('📊 Success type: ${bookingResult.runtimeType}');

          if (bookingResult != null) {
            print('✅ Booking created successfully in Supabase');
            print('📊 Created booking ID: ${bookingResult['id']}');

            // Simpan URL bukti pembayaran ke database jika ada
            if (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty) {
              await _saveBuktiPembayaranToDatabase(
                  _uploadedImageUrl!, bookingResult['id']);
            }

            // Refresh admin dashboard
            try {
              await AdminDashboardPage.refreshDashboardFromOutside();
              print('✅ Admin dashboard refreshed');
            } catch (e) {
              print('⚠️ Could not refresh admin dashboard: $e');
            }

            // Refresh booking count di home page
            try {
              await HomePage.refreshBookingCount();
              print('✅ Home page booking count refreshed');
            } catch (e) {
              print('⚠️ Could not refresh home page booking count: $e');
            }

            if (mounted) {
              // Clear any existing snackbars first
              ScaffoldMessenger.of(context).hideCurrentSnackBar();

              // Show success dialog
              await _showPaymentSuccessDialog();

              // Navigate to home page
              Navigator.of(context).pushReplacementNamed('/home');
            }
          } else {
            print('❌ Failed to create booking in Supabase');
            print('❌ Booking service returned false');

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Gagal membuat booking di database'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        } catch (e) {
          print('❌ Exception during booking creation: $e');
          print('❌ Exception type: ${e.runtimeType}');
          print('❌ Exception stack trace: ${StackTrace.current}');

          // Handle specific error cases
          String errorMessage = 'Terjadi kesalahan saat membuat booking';

          if (e.toString().contains('Booking sudah ada')) {
            errorMessage =
                'Booking sudah ada untuk lapangan, tanggal, dan waktu yang sama. Silakan pilih waktu lain.';
          } else if (e.toString().contains('duplicate key')) {
            errorMessage =
                'Booking sudah ada. Silakan cek riwayat booking Anda.';
          } else if (e.toString().contains('PostgrestException')) {
            errorMessage = 'Gagal terhubung ke database. Silakan coba lagi.';
          } else if (e.toString().contains('AuthException')) {
            errorMessage = 'Sesi Anda telah berakhir. Silakan login kembali.';
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 5),
              ),
            );
          }
        }
      } else {
        print('❌ Missing required data for booking:');
        print('  - User ID: $userId');
        print('  - Selected Date: $selectedDate');
        print('  - Selected Time: $selectedTime');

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
      print('❌ General error in _processPayment: $e');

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
      // Reset flags setelah selesai (baik sukses maupun error)
      if (mounted) {
        setState(() {
          _isProcessingPayment = false;
          _isCreatingBooking = false;
        });
      }
      print('🔄 Payment processing completed, flags reset');
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.bookingData['field'] as Map<String, dynamic>? ?? {};
    final totalPrice = widget.bookingData['totalPrice'] ??
        15000000.0; // Default 15 juta sesuai rekomendasi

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
            // Booking Summary Card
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

            // Payment Method Card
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
                          // Logo metode pembayaran dinamis
                          Builder(
                            builder: (context) {
                              // Pastikan nilai tidak null dan lowercase
                              final paymentMethod =
                                  (_selectedPaymentMethod ?? 'bni')
                                      .toLowerCase();
                              final logoPath = 'assets/logo/$paymentMethod.png';

                              return Image.asset(
                                logoPath,
                                width: 40,
                                height: 40,
                                errorBuilder: (context, error, stackTrace) {
                                  // Fallback ke icon jika logo tidak ditemukan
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

            // QR Code Card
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
                                  color: Colors.grey.withValues(alpha: 0.2),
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

            // Upload Bukti Pembayaran Card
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

                    // Upload area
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
                              ? Colors.green.withValues(alpha: 0.1)
                              : Colors.grey.shade50,
                        ),
                        child: Column(
                          children: [
                            if (_uploadedImageUrl != null) ...[
                              // Show uploaded image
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
                                '✅ Bukti pembayaran berhasil diupload',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ] else ...[
                              // Upload button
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

                    // Upload button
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

                    // Error message
                    if (_uploadError != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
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

            // Timer Card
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

            // Payment Button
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
                color: Colors.grey.withValues(alpha: 0.2),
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
