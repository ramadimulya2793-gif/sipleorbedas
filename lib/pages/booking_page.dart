import 'package:flutter/material.dart';
import '../services/supabase_booking_service.dart';
import '../services/supabase_auth_service.dart';
import '../services/notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingPage extends StatefulWidget {
  final Map<String, dynamic> field;

  const BookingPage({super.key, required this.field});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  DateTime? _selectedDate;
  String? _selectedTime;
  String? _selectedPaymentMethod;
  bool _showDatePicker = false;
  final bool _showPaymentPicker = false;
  bool _isCreatingBooking = false; // Add flag to prevent multiple bookings

  // Services
  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final SupabaseAuthService _authService = SupabaseAuthService();

  // Time slots state
  List<String> _availableTimeSlots = [];
  List<String> _bookedTimeSlots = [];
  bool _isLoadingTimeSlots = false;

  // User profile state
  Map<String, dynamic>? _userProfile;
  bool _isLoadingProfile = false;

  @override
  void initState() {
    super.initState();
    print('🔍 Booking page received field data:');
    print('  - Field: ${widget.field}');
    print('  - Field keys: ${widget.field.keys.toList()}');
    print('  - Field ID: ${widget.field['id']}');
    print('  - Field ID type: ${widget.field['id']?.runtimeType}');
    print('  - Field ID is null: ${widget.field['id'] == null}');
    print('  - Field ID is empty: ${widget.field['id']?.toString().isEmpty}');
    print('  - Field price: ${widget.field['price']}');
    print('  - Field price type: ${widget.field['price']?.runtimeType}');

    // Check if user is logged in and load profile
    _checkUserLogin();
    _loadUserProfile();
    _loadTimeSlots();
  }

  void _checkUserLogin() {
    final userId = _getCurrentUserId();
    if (userId == null) {
      print('⚠️ User not logged in, showing login prompt');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                  'Silakan login terlebih dahulu untuk melakukan booking'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Login',
                textColor: Colors.white,
                onPressed: () {
                  Navigator.pushNamed(context, '/login');
                },
              ),
            ),
          );
        }
      });
    } else {
      print('✅ User is logged in: $userId');
    }
  }

  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoadingProfile = true;
    });

    try {
      final profile = await _authService.getCurrentUserProfile();
      if (mounted) {
        setState(() {
          _userProfile = profile;
          _isLoadingProfile = false;
        });
        print('✅ User profile loaded: $profile');
      }
    } catch (e) {
      print('❌ Error loading user profile: $e');
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _loadTimeSlots() async {
    if (_selectedDate == null) return;

    setState(() {
      _isLoadingTimeSlots = true;
    });

    try {
      // Get available time slots
      _availableTimeSlots = await _bookingService.getAvailableTimeSlots(
        widget.field['id'],
        _selectedDate!,
      );

      // Get all time slots
      final allTimeSlots = [
        '10.00',
        '11.00',
        '12.00',
        '13.00',
        '14.00',
        '15.00',
        '16.00',
        '17.00',
        '18.00',
        '19.00',
        '20.00'
      ];

      // Calculate booked slots
      _bookedTimeSlots = allTimeSlots
          .where((slot) => !_availableTimeSlots.contains(slot))
          .toList();

      print('📅 Available slots: $_availableTimeSlots');
      print('📅 Booked slots: $_bookedTimeSlots');
    } catch (e) {
      print('❌ Error loading time slots: $e');
    } finally {
      setState(() {
        _isLoadingTimeSlots = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: SafeArea(
        child: Column(
          children: [
            // Header hitam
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
                      'Pesanan Anda',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Konten utama
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Data Pesanan Section
                    const Text(
                      'Data Pesanan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF211A2C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ringkasan pesanan lapangan anda',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedDate != null
                                      ? _getFormattedDate(_selectedDate!)
                                      : 'Pilih tanggal',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _selectedDate != null
                                        ? const Color(0xFF211A2C)
                                        : Colors.grey[400],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _selectedTime != null
                                      ? 'Jam $_selectedTime'
                                      : 'Pilih waktu',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _selectedTime != null
                                        ? Colors.grey[600]
                                        : Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              _showDateTimePicker();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color.fromARGB(255, 0, 129, 0),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              'Ubah',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Pemesan Section
                    const Text(
                      'Pemesan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF211A2C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kami akan mengirimkan semua e-tiket/voucher dari pesanan ini kepada kontak yang diisi di profil kamu',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_isLoadingProfile)
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  Text(
                                    _userProfile?['name'] ?? 'User',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF211A2C),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                if (!_isLoadingProfile)
                                  Text(
                                    _userProfile?['phone'] ?? '+62812345678',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              // Navigate to profile page to edit user data
                              await Navigator.pushNamed(context, '/profile');
                              // Refresh profile data when returning from profile page
                              _loadUserProfile();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color.fromARGB(255, 0, 129, 0),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              'Ubah',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Pembayaran Section
                    const Text(
                      'Pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF211A2C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Lakukan pembayaran anda dengan mudah',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _selectedPaymentMethod != null
                                ? Row(
                                    children: [
                                      // Logo payment method
                                      Container(
                                        width: 50,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Image.asset(
                                          _getPaymentMethodLogo(
                                              _selectedPaymentMethod!),
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      // Payment method name
                                      Text(
                                        _selectedPaymentMethod!,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF211A2C),
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    'Pilih Metode Pembayaran',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              _showPaymentMethodPicker();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color.fromARGB(255, 0, 129, 0),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              'Ubah',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer dengan total harga dan tombol pembayaran
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Harga Total',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF211A2C),
                        ),
                      ),
                      Text(
                        _formatPriceWithDots(widget.field['price']),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF211A2C),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // Check if user is logged in first
                        final userId = _getCurrentUserId();
                        if (userId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                  'Silakan login terlebih dahulu untuk melakukan booking'),
                              backgroundColor: Colors.orange,
                              duration: const Duration(seconds: 3),
                              action: SnackBarAction(
                                label: 'Login',
                                textColor: Colors.white,
                                onPressed: () {
                                  Navigator.pushNamed(context, '/login');
                                },
                              ),
                            ),
                          );
                          return;
                        }

                        if (_selectedDate == null ||
                            _selectedTime == null ||
                            _selectedPaymentMethod == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Silahkan Isi Data Pesanan Anda'),
                              backgroundColor: Colors.orange,
                              duration: Duration(seconds: 3),
                            ),
                          );
                          return;
                        }
                        // Navigasi ke halaman konfirmasi pembayaran
                        print('🔍 DEBUG PRICE:');
                        print('  - Field price: ${widget.field['price']}');
                        print(
                            '  - Field price type: ${widget.field['price']?.runtimeType}');
                        print(
                            '  - Cleaned price: ${_cleanPrice(widget.field['price'])}');
                        print(
                            '  - Total price to send: ${widget.field['price'] is num ? widget.field['price'] : double.tryParse(_cleanPrice(widget.field['price'])) ?? 0}');

                        print('🔍 DEBUG FIELD DATA:');
                        print('  - Field data: ${widget.field}');
                        print('  - Field keys: ${widget.field.keys.toList()}');
                        print('  - Field ID: ${widget.field['id']}');
                        print(
                            '  - Field ID type: ${widget.field['id']?.runtimeType}');

                        Navigator.pushNamed(
                          context,
                          '/konfirmasi-pembayaran',
                          arguments: {
                            'field': widget.field,
                            'selectedDate': _selectedDate,
                            'selectedTime': _selectedTime,
                            'selectedPaymentMethod': _selectedPaymentMethod,
                            // Gunakan harga yang sebenarnya dari rekomendasi
                            'totalPrice': widget.field['price'] is num
                                ? widget.field['price'].toDouble()
                                : _parsePriceFromString(widget.field['price']),
                          },
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 0, 129, 0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Pembayaran',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // List libur nasional Indonesia 2024
  List<DateTime> _getNationalHolidays() {
    return [
      DateTime(2024, 1, 1), // Tahun Baru 2024
      DateTime(2024, 2, 8), // Isra Mikraj
      DateTime(2024, 2, 10), // Tahun Baru Imlek 2575
      DateTime(2024, 3, 11), // Hari Suci Nyepi
      DateTime(2024, 4, 10), // Hari Raya Idul Fitri
      DateTime(2024, 4, 11), // Hari Raya Idul Fitri
      DateTime(2024, 4, 12), // Hari Raya Idul Fitri
      DateTime(2024, 5, 1), // Hari Buruh Internasional
      DateTime(2024, 5, 9), // Hari Kenaikan Isa Almasih
      DateTime(2024, 5, 23), // Hari Raya Waisak
      DateTime(2024, 6, 17), // Hari Raya Idul Adha
      DateTime(2024, 7, 8), // Tahun Baru Islam 1446 Hijriyah
      DateTime(2024, 8, 17), // Hari Kemerdekaan RI
      DateTime(2024, 9, 16), // Hari Raya Natal
      DateTime(2024, 9, 28), // Maulid Nabi Muhammad SAW
    ];
  }

  bool _isWeekend(DateTime date) {
    return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
  }

  bool _isNationalHoliday(DateTime date) {
    final holidays = _getNationalHolidays();
    return holidays.any((holiday) =>
        holiday.year == date.year &&
        holiday.month == date.month &&
        holiday.day == date.day);
  }

  String _getFormattedDate(DateTime date) {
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
    return '${days[date.weekday % 7]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getPaymentMethodLogo(String methodName) {
    switch (methodName) {
      case 'BCA':
        return 'assets/logo/bca.png';
      case 'BNI':
        return 'assets/logo/bni.png';
      case 'Mandiri':
        return 'assets/logo/mandiri.png';
      case 'OVO':
        return 'assets/logo/ovo.png';
      case 'DANA':
        return 'assets/logo/dana.png';
      case 'GoPay':
        return 'assets/logo/gopay.png';
      case 'LinkAja':
        return 'assets/logo/linkaja.png';
      case 'QRIS':
        return 'assets/logo/qris.png';
      default:
        return 'assets/logo/bni.png'; // Default fallback
    }
  }

  void _showDateTimePicker() {
    print('🔍 Field data being passed to modal:');
    print('  - Field: ${widget.field}');
    print('  - Field ID: ${widget.field['id']}');
    print('  - Field ID type: ${widget.field['id'].runtimeType}');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DateTimePickerModal(
        selectedDate: _selectedDate ?? DateTime.now(),
        selectedTime: _selectedTime,
        fieldId: _getFieldIdSync(widget.field), // Use synchronous method
        bookingService: _bookingService,
        availableTimeSlots: _availableTimeSlots,
        bookedTimeSlots: _bookedTimeSlots,
        isLoadingTimeSlots: _isLoadingTimeSlots,
        field: widget.field,
        onDateChanged: (date) {
          setState(() {
            _selectedDate = date;
          });
          _loadTimeSlots(); // Reload time slots when date changes

          // Don't close modal yet, wait for time selection
          print('📅 Date selected: $date');
        },
        onTimeChanged: (time) {
          setState(() {
            _selectedTime = time;
          });

          // Don't create booking here, let the payment button handle it
          print('⏰ Time selected: $time');
        },
        onConfirm: () {
          print('🔄 onConfirm called from parent widget');
          // Only update parent state, don't close modal here
          setState(() {
            _showDatePicker = false;
          });
          // Modal will be closed by booking button
        },
      ),
    );
  }

  void _showPaymentMethodPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PaymentMethodModal(
        selectedPaymentMethod: _selectedPaymentMethod,
        onPaymentMethodChanged: (method) {
          setState(() {
            _selectedPaymentMethod = method;
          });
        },
        onConfirm: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  String? _getCurrentUserId() {
    try {
      print('🔍 Checking Supabase auth...');

      // Use the existing auth service
      final currentUser = _authService.currentUser;
      print('🔍 Current user from auth service: $currentUser');

      if (currentUser != null) {
        print('✅ Current logged-in user: ${currentUser.id}');
        print('✅ User email: ${currentUser.email}');
        return currentUser.id;
      } else {
        // Try direct Supabase client as fallback
        final client = Supabase.instance.client;
        final user = client.auth.currentUser;
        print('🔍 Direct client user: $user');

        if (user != null) {
          print('✅ Found user from direct client: ${user.id}');
          return user.id;
        }

        // Try to get from session
        final session = client.auth.currentSession;
        print('🔍 Current session: $session');

        if (session != null) {
          print('✅ Found user from session: ${session.user.id}');
          return session.user.id;
        }

        print('❌ No logged-in user found');
        return null;
      }
    } catch (e) {
      print('❌ Error getting current user: $e');
      return null;
    }
  }

  String _getFieldIdSync(Map<String, dynamic> field) {
    print('🔍 Extracting field ID synchronously from: $field');

    // Try different possible field ID keys
    final id = field['id'] ?? field['field_id'] ?? field['fieldId'];
    print('🔍 Raw ID: $id');

    if (id != null && id.toString().isNotEmpty) {
      String idString = id.toString();

      // Ensure it's a valid UUID format
      if (!idString.contains('-')) {
        print('⚠️ Field ID is not UUID format, converting...');
        idString = '00000000-0000-0000-0000-${idString.padLeft(12, '0')}';
      }

      print('✅ Field ID extracted: $idString');
      return idString;
    }

    // Fallback to test UUID
    print('⚠️ Using fallback field ID');
    return '00000000-0000-0000-0000-000000000001';
  }

  Future<String> _getFieldId(Map<String, dynamic> field) async {
    print('🔍 Extracting field ID from: $field');

    // Try different possible field ID keys
    final id = field['id'] ?? field['field_id'] ?? field['fieldId'];
    print('🔍 Raw ID: $id');

    if (id != null && id.toString().isNotEmpty) {
      String idString = id.toString();

      // Ensure it's a valid UUID format
      if (!idString.contains('-')) {
        print('⚠️ Field ID is not UUID format, converting...');
        idString = '00000000-0000-0000-0000-${idString.padLeft(12, '0')}';
      }

      print('✅ Field ID extracted: $idString');
      return idString;
    }

    // If no valid ID found, try to get from database by field name
    print('❌ No valid field ID found, trying to get from database...');
    try {
      final fieldName = field['name']?.toString() ?? '';
      if (fieldName.isNotEmpty) {
        final validFieldId = await _bookingService.getValidFieldId(fieldName);
        if (validFieldId != null) {
          print('✅ Found valid field ID from database: $validFieldId');
          return validFieldId;
        }
      }
    } catch (e) {
      print('❌ Error getting field ID from database: $e');
    }

    // Fallback to test UUID
    print('⚠️ Using fallback field ID');
    return '00000000-0000-0000-0000-000000000001';
  }

  String _formatPriceWithDots(dynamic price) {
    if (price == null) return 'Rp 0';

    String priceStr = price.toString();
    // Remove any "Rp", "Rp.", spaces, and non-numeric characters
    priceStr = priceStr.replaceAll(RegExp(r'Rp\.?\s*'), '');
    priceStr = priceStr.replaceAll('.', ''); // Hapus titik ribuan
    priceStr = priceStr.replaceAll(RegExp(r'[^0-9]'), '');

    if (priceStr.isEmpty) return 'Rp 0';

    int? number = int.tryParse(priceStr);
    if (number == null) return 'Rp 0';

    // Format with thousand separators (dots)
    String formatted = number.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );

    return 'Rp $formatted';
  }

  String _cleanPrice(dynamic price) {
    if (price == null) return '0';
    String priceStr = price.toString();
    // Remove any "Rp", "Rp.", spaces, and non-numeric characters
    priceStr = priceStr.replaceAll(RegExp(r'Rp\.?\s*'), '');
    priceStr = priceStr.replaceAll('.', ''); // Hapus titik ribuan
    priceStr = priceStr.replaceAll(RegExp(r'[^0-9]'), '');

    if (priceStr.isEmpty) return '0';
    return priceStr;
  }

  double _getActualPrice(dynamic price) {
    if (price == null) return 0.0;

    // If price is already numeric, return it directly
    if (price is num) {
      return price.toDouble();
    }

    // If price is a string, try to parse it
    String priceStr = price.toString();

    // Remove any "Rp", "Rp.", spaces, and non-numeric characters
    priceStr = priceStr.replaceAll(RegExp(r'Rp\.?\s*'), '');
    priceStr = priceStr.replaceAll('.', ''); // Hapus titik ribuan
    priceStr = priceStr.replaceAll(RegExp(r'[^0-9]'), '');

    if (priceStr.isEmpty) return 0.0;

    final result = double.tryParse(priceStr) ?? 0.0;
    print('🔍 Price conversion: $price -> $result');
    return result;
  }

  double _getReasonablePrice(dynamic price) {
    if (price == null) return 15000000.0; // Default 15 juta sesuai rekomendasi

    double result = 0.0;

    // If price is already numeric, use it
    if (price is num) {
      result = price.toDouble();
    } else {
      // If price is a string, try to parse it
      String priceStr = price.toString();

      // Remove any "Rp", "Rp.", spaces, and non-numeric characters
      priceStr = priceStr.replaceAll(RegExp(r'Rp\.?\s*'), '');
      priceStr = priceStr.replaceAll('.', ''); // Hapus titik ribuan
      priceStr = priceStr.replaceAll(RegExp(r'[^0-9]'), '');

      if (priceStr.isNotEmpty) {
        result = double.tryParse(priceStr) ?? 0.0;
      }
    }

    // Use original price without any capping
    if (result <= 0) {
      print('⚠️ Price too small or zero: $result, using default 15000000');
      result = 15000000.0; // Default 15 juta sesuai rekomendasi
    }

    print('🔍 Original price: $price -> $result');
    return result;
  }

  double _parsePriceFromString(String priceStr) {
    // Remove any "Rp", "Rp.", spaces, and non-numeric characters
    priceStr = priceStr.replaceAll(RegExp(r'Rp\.?\s*'), '');
    priceStr = priceStr.replaceAll('.', ''); // Hapus titik ribuan
    priceStr = priceStr.replaceAll(RegExp(r'[^0-9]'), '');

    if (priceStr.isEmpty) return 0.0;

    final result = double.tryParse(priceStr) ?? 0.0;
    print('🔍 Parsed price from string: $priceStr -> $result');
    return result;
  }

  Future<void> _createBooking() async {
    // Prevent multiple booking creation
    if (_isCreatingBooking) {
      print(
          '⚠️ Booking creation already in progress, ignoring duplicate request');
      return;
    }

    print('🔘 _createBooking called - START');
    setState(() {
      _isCreatingBooking = true; // Set flag to prevent multiple requests
    });

    print('🔘 _createBooking called');
    print('📅 Selected date: $_selectedDate');
    print('⏰ Selected time: $_selectedTime');
    print('🏟️ Field data: ${widget.field}');
    print('🏟️ Field keys: ${widget.field.keys.toList()}');

    try {
      // Create booking
      final userId = _getCurrentUserId();
      print('👤 User ID: $userId');
      print('👤 User ID is null: ${userId == null}');
      print('👤 User ID is empty: ${userId?.isEmpty}');

      // Get field ID from field data directly
      final fieldId = await _getFieldId(widget.field);
      print('🏟️ Using field ID: $fieldId');
      print('🏟️ Field ID is null: ${fieldId == null}');
      print('🏟️ Field ID is empty: ${fieldId.isEmpty}');
      print('🏟️ Field ID length: ${fieldId.length}');

      // Check if user is logged in
      if (userId == null) {
        print('❌ User not logged in');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('Silakan login terlebih dahulu untuk melakukan booking'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      if (fieldId.isNotEmpty) {
        print('✅ Creating booking...');
        print('📊 Booking parameters:');
        print('  - Field ID: $fieldId');
        print('  - User ID: $userId');
        print('  - Date: $_selectedDate');
        print('  - Time: $_selectedTime');
        print('  - Price: ${widget.field['price']}');
        print('  - User ID type: ${userId.runtimeType}');
        print('  - Field ID type: ${fieldId.runtimeType}');

        final bookingResult = await _bookingService.createBooking(
          fieldId: fieldId,
          userId: userId,
          bookingDate: _selectedDate!,
          timeSlot: _selectedTime!,
          paymentMethod: _selectedPaymentMethod ??
              'Tidak Diketahui', // Gunakan payment method yang sebenarnya
          totalPrice: widget.field['price'] is num
              ? widget.field['price'].toDouble()
              : _parsePriceFromString(widget.field['price']),
        );

        print('📊 Booking result: $bookingResult');
        print('📊 Success type: ${bookingResult.runtimeType}');

        if (bookingResult != null) {
          print('✅ Booking successful!');

          // Schedule booking reminder
          try {
            final bookingId = DateTime.now().millisecondsSinceEpoch.toString();
            final fieldName = widget.field['name'] ?? 'Lapangan';

            await NotificationService.scheduleBookingReminder(
              bookingId: bookingId,
              bookingDate: _selectedDate!,
              fieldName: fieldName,
              timeSlot: _selectedTime!,
              customReminderTime: '10 detik sebelum', // For testing
            );

            print('✅ Booking reminder scheduled');
          } catch (e) {
            print('❌ Error scheduling reminder: $e');
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Pesanan Berhasil'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
          }
        } else {
          print('❌ Booking failed');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Gagal membuat booking. Silakan coba lagi.'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      } else {
        print('❌ Cannot create booking - User ID: $userId, Field ID: $fieldId');
        print('🔍 Debug info:');
        print('  - User ID is null: ${userId == null}');
        print('  - User ID is empty: ${userId.isEmpty}');
        print('  - Field ID is null: ${fieldId == null}');
        print('  - Field ID is empty: ${fieldId.isEmpty}');
        print('  - Field ID length: ${fieldId.length}');
        print('  - Condition: userId != null && fieldId.isNotEmpty');
        print('  - Result: ${fieldId.isNotEmpty}');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data tidak lengkap untuk membuat booking'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error creating booking: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan saat membuat booking: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      // Reset flag after completion
      if (mounted) {
        setState(() {
          _isCreatingBooking = false;
        });
      }
      print('🔘 _createBooking called - END');
    }
  }
}

class _DateTimePickerModal extends StatefulWidget {
  final DateTime selectedDate;
  final String? selectedTime;
  final String fieldId;
  final SupabaseBookingService bookingService;
  final List<String> availableTimeSlots;
  final List<String> bookedTimeSlots;
  final bool isLoadingTimeSlots;
  final Map<String, dynamic> field; // Add field data
  final Function(DateTime) onDateChanged;
  final Function(String) onTimeChanged;
  final VoidCallback onConfirm;

  const _DateTimePickerModal({
    required this.selectedDate,
    required this.selectedTime,
    required this.fieldId,
    required this.bookingService,
    required this.availableTimeSlots,
    required this.bookedTimeSlots,
    required this.isLoadingTimeSlots,
    required this.field,
    required this.onDateChanged,
    required this.onTimeChanged,
    required this.onConfirm,
  });

  @override
  State<_DateTimePickerModal> createState() => _DateTimePickerModalState();
}

class _DateTimePickerModalState extends State<_DateTimePickerModal> {
  late DateTime _currentMonth;
  late DateTime _selectedDate;
  String? _selectedTime;
  final String _selectedStatus = 'Selected';

  final List<String> _timeSlots = [
    '10.00',
    '11.00',
    '12.00',
    '13.00',
    '14.00',
    '15.00',
    '16.00',
    '17.00',
    '18.00',
    '19.00',
    '20.00'
  ];

  final List<String> _bookedSlots = ['11.00', '14.00', '16.00', '20.00'];

  // List libur nasional Indonesia 2024
  List<DateTime> _getNationalHolidays() {
    return [
      DateTime(2024, 1, 1), // Tahun Baru 2024
      DateTime(2024, 2, 8), // Isra Mikraj
      DateTime(2024, 2, 10), // Tahun Baru Imlek 2575
      DateTime(2024, 3, 11), // Hari Suci Nyepi
      DateTime(2024, 4, 10), // Hari Raya Idul Fitri
      DateTime(2024, 4, 11), // Hari Raya Idul Fitri
      DateTime(2024, 4, 12), // Hari Raya Idul Fitri
      DateTime(2024, 5, 1), // Hari Buruh Internasional
      DateTime(2024, 5, 9), // Hari Kenaikan Isa Almasih
      DateTime(2024, 5, 23), // Hari Raya Waisak
      DateTime(2024, 6, 17), // Hari Raya Idul Adha
      DateTime(2024, 7, 8), // Tahun Baru Islam 1446 Hijriyah
      DateTime(2024, 8, 17), // Hari Kemerdekaan RI
      DateTime(2024, 9, 16), // Hari Raya Natal
      DateTime(2024, 9, 28), // Maulid Nabi Muhammad SAW
    ];
  }

  bool _isWeekend(DateTime date) {
    return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
  }

  bool _isNationalHoliday(DateTime date) {
    final holidays = _getNationalHolidays();
    return holidays.any((holiday) =>
        holiday.year == date.year &&
        holiday.month == date.month &&
        holiday.day == date.day);
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth =
        DateTime(now.year, now.month, 1); // Always start with current month
    _selectedDate = widget.selectedDate; // Use the passed selected date
    _selectedTime = widget.selectedTime;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Calendar Section
                  _buildCalendarSection(),

                  const SizedBox(height: 30),

                  // Time Slot Section
                  _buildTimeSlotSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Month header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _getMonthYearText(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF211A2C),
              ),
            ),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(
                          _currentMonth.year, _currentMonth.month - 1, 1);
                    });
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(
                          _currentMonth.year, _currentMonth.month + 1, 1);
                    });
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Days of week
        Row(
          children:
              ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'].map((day) {
            return Expanded(
              child: Text(
                day,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF6B7280),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 10),

        // Calendar grid
        _buildCalendarGrid(),
      ],
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth =
        DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDayOfMonth =
        DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday % 7; // Convert to Sunday = 0

    final daysInMonth = lastDayOfMonth.day;
    final totalCells = firstWeekday + daysInMonth;
    final weeks = (totalCells / 7).ceil();

    return Column(
      children: List.generate(weeks, (weekIndex) {
        return Row(
          children: List.generate(7, (dayIndex) {
            final cellIndex = weekIndex * 7 + dayIndex;
            final dayNumber = cellIndex - firstWeekday + 1;

            if (dayNumber < 1 || dayNumber > daysInMonth) {
              return const Expanded(child: SizedBox());
            }

            final date =
                DateTime(_currentMonth.year, _currentMonth.month, dayNumber);
            final isSelected = date.year == _selectedDate.year &&
                date.month == _selectedDate.month &&
                date.day == _selectedDate.day;
            const isPast = false; // Allow all dates to be selectable
            final isWeekend = _isWeekend(date);
            final isHoliday = _isNationalHoliday(date);

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedDate = date;
                  });
                  // Call the callback to update parent widget
                  widget.onDateChanged(date);
                },
                child: Container(
                  height: 40,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.red : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        dayNumber.toString(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : (isWeekend || isHoliday)
                                  ? Colors.red
                                  : Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  Widget _buildTimeSlotSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date header
        Text(
          _getSelectedDateText(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF211A2C),
          ),
        ),

        const SizedBox(height: 8),

        // Subtitle
        const Text(
          'Pilih waktu bermainmu',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF6B7280),
          ),
        ),

        const SizedBox(height: 20),

        // Status filters
        Row(
          children: [
            _buildStatusFilter(
                'Available', const Color.fromARGB(255, 7, 204, 0), false),
            const SizedBox(width: 10),
            _buildStatusFilter('Booked', Colors.grey[600]!, false),
            const SizedBox(width: 10),
            _buildStatusFilter('Selected', Colors.yellow, true),
          ],
        ),

        const SizedBox(height: 20),

        // Loading indicator
        if (widget.isLoadingTimeSlots)
          const Center(
            child: CircularProgressIndicator(),
          )
        else
          // Time slots grid
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _timeSlots.map((time) {
              final isBooked = widget.bookedTimeSlots.contains(time);
              final isSelected = _selectedTime == time;

              Color backgroundColor;
              if (isSelected) {
                backgroundColor = Colors.yellow;
              } else if (isBooked) {
                backgroundColor = Colors.grey[600]!;
              } else {
                backgroundColor = const Color.fromARGB(255, 7, 204, 0);
              }

              return GestureDetector(
                onTap: isBooked
                    ? null
                    : () {
                        setState(() {
                          _selectedTime = time;
                        });
                        // Call the callback to update parent widget
                        widget.onTimeChanged(time);
                      },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    time,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? Colors.black
                          : isBooked
                              ? Colors.white
                              : Colors.black,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

        const SizedBox(height: 30),

        // Booking button
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: (_selectedTime != null)
                ? () async {
                    print('🔘 Booking button pressed');
                    print('📅 Selected date: $_selectedDate');
                    print('⏰ Selected time: $_selectedTime');

                    // Call parent widget to create booking
                    widget.onTimeChanged(_selectedTime!);

                    // Close modal
                    Navigator.of(context).pop();
                    print('✅ Modal closed after booking button');
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: (_selectedTime != null)
                  ? const Color.fromARGB(255, 0, 129, 0)
                  : Colors.grey[100],
              foregroundColor:
                  (_selectedTime != null) ? Colors.white : Colors.grey[400],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: Text(
                (_selectedTime != null) ? 'Booking' : 'Pilih Tanggal & Waktu'),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusFilter(String label, Color color, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? Colors.yellow : color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isSelected
              ? Colors.black
              : label == 'Available'
                  ? Colors.black
                  : Colors.white,
        ),
      ),
    );
  }

  String _getMonthYearText() {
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
    return '${months[_currentMonth.month - 1]} ${_currentMonth.year}';
  }

  String _getSelectedDateText() {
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
    return '${days[_selectedDate.weekday % 7]}, ${_selectedDate.day} ${months[_selectedDate.month - 1]} ${_selectedDate.year}';
  }
}

class _PaymentMethodModal extends StatefulWidget {
  final String? selectedPaymentMethod;
  final Function(String) onPaymentMethodChanged;
  final VoidCallback onConfirm;

  const _PaymentMethodModal({
    required this.selectedPaymentMethod,
    required this.onPaymentMethodChanged,
    required this.onConfirm,
  });

  @override
  State<_PaymentMethodModal> createState() => _PaymentMethodModalState();
}

class _PaymentMethodModalState extends State<_PaymentMethodModal> {
  String? _selectedPaymentMethod;

  final List<Map<String, String>> _bankMethods = [
    {'name': 'BCA', 'logo': 'assets/logo/bca.png'},
    {'name': 'BNI', 'logo': 'assets/logo/bni.png'},
    {'name': 'Mandiri', 'logo': 'assets/logo/mandiri.png'},
  ];

  final List<Map<String, String>> _ewalletMethods = [
    {'name': 'QRIS', 'logo': 'assets/logo/qris.png'},
    {'name': 'DANA', 'logo': 'assets/logo/dana.png'},
    {'name': 'GoPay', 'logo': 'assets/logo/gopay.png'},
    {'name': 'OVO', 'logo': 'assets/logo/ovo.png'},
    {'name': 'LinkAja', 'logo': 'assets/logo/linkaja.png'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedPaymentMethod = widget.selectedPaymentMethod;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(height: 20),

          // Title
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  'Pilih Metode Pembayaran',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bank Transfer Section
                  const Text(
                    'Transfer Bank',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._bankMethods.map((method) => _buildPaymentOption(method)),

                  const SizedBox(height: 24),

                  // E-Wallet Section
                  const Text(
                    'E-Wallet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._ewalletMethods
                      .map((method) => _buildPaymentOption(method)),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedPaymentMethod != null
                    ? () {
                        widget.onPaymentMethodChanged(_selectedPaymentMethod!);
                        widget.onConfirm();
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF008100),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Pilih',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(Map<String, String> method) {
    final isSelected = _selectedPaymentMethod == method['name'];

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentMethod = method['name'];
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? const Color(0xFF008100) : Colors.grey[300]!,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? const Color(0xFF008100).withOpacity(0.1)
              : Colors.white,
        ),
        child: Row(
          children: [
            Image.asset(
              method['logo']!,
              width: 40,
              height: 40,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                method['name']!,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? const Color(0xFF008100) : Colors.black87,
                ),
              ),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      isSelected ? const Color(0xFF008100) : Colors.grey[400]!,
                  width: 2,
                ),
                color:
                    isSelected ? const Color(0xFF008100) : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
