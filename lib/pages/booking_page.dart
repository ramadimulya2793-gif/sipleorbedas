import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../services/supabase_booking_service.dart';
import '../services/supabase_auth_service.dart';
import '../widgets/document_upload_widget.dart';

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
  bool _isCreatingBooking = false;
  final List<String> _uploadedDocumentUrls = [];
  DateTime? _bookingStartTime;
  Duration _remainingTime = const Duration(hours: 24);

  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final SupabaseAuthService _authService = SupabaseAuthService();

  List<int> _bookedHours = [];
  bool _isLoadingTimeSlots = true;

  Map<String, dynamic>? _userProfile;
  bool _isLoadingProfile = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _bookingStartTime = DateTime.now();
    _startCountdown();
    _fetchBookedHours(_selectedDate!); // Fetch for today on init
    _checkUserLogin();
    _loadUserProfile();
  }

  void _startCountdown() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          final now = DateTime.now();
          final deadline = _bookingStartTime!.add(const Duration(hours: 24));
          _remainingTime = deadline.difference(now);

          if (_remainingTime.isNegative) {
            _remainingTime = Duration.zero;
          }
        });
        _startCountdown();
      }
    });
  }

  void _checkUserLogin() {
    final userId = _getCurrentUserId();
    if (userId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                  'Silakan masuk terlebih dahulu untuk melakukan pemesanan'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Masuk',
                textColor: Colors.white,
                onPressed: () {
                  Navigator.pushNamed(context, '/login');
                },
              ),
            ),
          );
        }
      });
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
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  Future<void> _fetchBookedHours(DateTime date) async {
    if (widget.field['id'] == null) return;
    setState(() {
      _isLoadingTimeSlots = true;
    });
    try {
      final hours =
          await _bookingService.getBookedHours(widget.field['id'], date);
      if (mounted) {
        setState(() {
          _bookedHours = hours;
          _isLoadingTimeSlots = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingTimeSlots = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(color: Colors.black),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back,
                        color: Colors.yellow, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.receipt_long,
                      color: Colors.yellow, size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Pesanan Anda',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            // Main Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Order Details
                    _buildSectionHeader(
                        'Data Pesanan', 'Ringkasan pesanan lapangan anda'),
                    _buildOrderDetailsCard(),
                    const SizedBox(height: 12),
                    // Booker Details
                    _buildSectionHeader('Pemesan',
                        'Kami akan mengirimkan semua e-tiket/voucher dari pesanan ini kepada kontak yang diisi di profil kamu'),
                    _buildBookerDetailsCard(),
                    const SizedBox(height: 24),
                    // Payment Details
                    _buildSectionHeader(
                        'Pembayaran', 'Lakukan pembayaran anda dengan mudah'),
                    _buildPaymentMethodCard(),
                    const SizedBox(height: 24),

                    // Countdown Timer
                    if (_remainingTime > Duration.zero)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer, color: Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sisa waktu upload dokumen: ${_formatDuration(_remainingTime)}',
                                style: const TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Document Upload
                    _buildSectionHeader('Dokumen Rekomendasi Kepala Dinas',
                        'Upload dokumen rekomendasi dari Dinas Pemuda dan Olahraga'),
                    _buildDocumentUploadCardWithInfo(),
                  ],
                ),
              ),
            ),
            // Footer
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours.remainder(24));
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF211A2C))),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildOrderDetailsCard() {
    return _buildCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedDate != null
                      ? DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                          .format(_selectedDate!)
                      : 'Pilih tanggal',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _selectedDate != null
                          ? const Color(0xFF211A2C)
                          : Colors.grey[400]),
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedTime != null ? 'Jam $_selectedTime' : 'Pilih waktu',
                  style: TextStyle(
                      fontSize: 14,
                      color: _selectedTime != null
                          ? Colors.grey[600]
                          : Colors.grey[400]),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: _showDateTimePicker,
            style: _greenButtonStyle(),
            child: const Text('Ubah'),
          ),
        ],
      ),
    );
  }

  Widget _buildBookerDetailsCard() {
    return _buildCard(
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
                      child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Text(_userProfile?['name'] ?? 'Pengguna',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF211A2C))),
                const SizedBox(height: 4),
                if (!_isLoadingProfile)
                  Text(_userProfile?['phone'] ?? '+62812345678',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600])),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              await Navigator.pushNamed(context, '/profile');
              _loadUserProfile();
            },
            style: _greenButtonStyle(),
            child: const Text('Ubah'),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard() {
    return _buildCard(
      child: Row(
        children: [
          Expanded(
            child: _selectedPaymentMethod != null
                ? Row(
                    children: [
                      Image.asset(
                          _getPaymentMethodLogo(_selectedPaymentMethod!),
                          width: 50,
                          height: 50,
                          fit: BoxFit.contain),
                      const SizedBox(width: 12),
                      Text(_selectedPaymentMethod!,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF211A2C))),
                    ],
                  )
                : Text('Pilih Metode Pembayaran',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[400])),
          ),
          ElevatedButton(
            onPressed: _showPaymentMethodPicker,
            style: _greenButtonStyle(),
            child: const Text('Ubah'),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentUploadCardWithInfo() {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DocumentUploadWidget(
                  onDocumentsUploaded: (urls) {
                    setState(() {
                      _uploadedDocumentUrls.clear();
                      _uploadedDocumentUrls.addAll(urls);
                    });
                  },
                  existingDocuments: _uploadedDocumentUrls,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.info_outline, color: Colors.blue),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Row(
                        children: [
                          Icon(Icons.info, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Informasi Dokumen'),
                        ],
                      ),
                      content: const Text(
                        'File Dokumen Rekomendasi Yang Sudah Di Tanda Tangan Kepala Dinas Pemuda dan Olahraga Kabupaten Bandung',
                        style: TextStyle(fontSize: 16),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Mengerti'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Batas waktu upload: 24 jam dari pemesanan',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))
      ]),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Harga Total',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF211A2C))),
              Text(
                  NumberFormat.currency(
                          locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
                      .format(_parsePrice(widget.field['price'])),
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF211A2C))),
            ],
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_isCreatingBooking ||
                      _uploadedDocumentUrls.isEmpty ||
                      _remainingTime == Duration.zero)
                  ? null
                  : _processBooking,
              style: ElevatedButton.styleFrom(
                backgroundColor: (_isCreatingBooking ||
                        _uploadedDocumentUrls.isEmpty ||
                        _remainingTime == Duration.zero)
                    ? Colors.grey
                    : const Color.fromARGB(255, 0, 129, 0),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _isCreatingBooking
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(
                      _uploadedDocumentUrls.isEmpty
                          ? 'Upload Dokumen Terlebih Dahulu'
                          : _remainingTime == Duration.zero
                              ? 'Waktu Upload Habis'
                              : 'Pembayaran',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processBooking() async {
    if (_selectedTime != null &&
        _bookedHours.contains(int.tryParse(_selectedTime!.split('.')[0]))) {
      _showErrorDialog('Waktu Sudah Dipesan',
          'Waktu yang Anda pilih sudah dipesan. Silakan pilih waktu lain.');
      return;
    }
    if (_getCurrentUserId() == null) {
      _showErrorSnackbar(
          'Silakan masuk terlebih dahulu untuk melakukan pemesanan',
          actionLabel: 'Masuk',
          onAction: () => Navigator.pushNamed(context, '/login'));
      return;
    }
    if (_selectedDate == null ||
        _selectedTime == null ||
        _selectedPaymentMethod == null) {
      _showErrorSnackbar('Silakan lengkapi data pesanan Anda');
      return;
    }

    setState(() {
      _isCreatingBooking = true;
    });

    final result = await Navigator.pushNamed(context, '/konfirmasi-pembayaran',
        arguments: {
          'field': widget.field,
          'selectedDate': _selectedDate,
          'selectedTime': _selectedTime,
          'selectedPaymentMethod': _selectedPaymentMethod,
          'totalPrice': _parsePrice(widget.field['price']),
          'documentUrls': _uploadedDocumentUrls,
        });

    if (result == true) {
      await _fetchBookedHours(_selectedDate!);
    }

    if (mounted) {
      setState(() {
        _isCreatingBooking = false;
      });
    }
  }

  void _showDateTimePicker() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DateTimePickerModal(
        selectedDate: _selectedDate ?? DateTime.now(),
        selectedTime: _selectedTime,
        fieldId: _getFieldIdSync(widget.field),
        bookingService: _bookingService,
        onDateTimeChanged: (date, time) {
          setState(() {
            _selectedDate = date;
            _selectedTime = time;
          });
        },
        onConfirm: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  double _parsePrice(dynamic price) {
    if (price is num) {
      return price.toDouble();
    }
    if (price is String) {
      try {
        // Remove non-numeric characters except for the decimal separator
        final sanitizedPrice = price.replaceAll(RegExp(r'[^0-9]'), '');
        return double.parse(sanitizedPrice);
      } catch (e) {
        print('Error parsing price: $e');
        return 0.0;
      }
    }
    return 0.0;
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
        onConfirm: () => Navigator.pop(context),
      ),
    );
  }

  // Helper Methods
  void _showErrorDialog(String title, String content) {
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(title),
                content: Text(content),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'))
                ]));
  }

  void _showErrorSnackbar(String message,
      {String? actionLabel, VoidCallback? onAction}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.orange,
      duration: const Duration(seconds: 3),
      action: actionLabel != null && onAction != null
          ? SnackBarAction(
              label: actionLabel, textColor: Colors.white, onPressed: onAction)
          : null,
    ));
  }

  ButtonStyle _greenButtonStyle() {
    return ElevatedButton.styleFrom(
        backgroundColor: const Color.fromARGB(255, 0, 129, 0),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8));
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2))
          ]),
      child: child,
    );
  }

  String? _getCurrentUserId() => _authService.currentUser?.id;
  String _getFieldIdSync(Map<String, dynamic> field) =>
      field['id']?.toString() ?? '00000000-0000-0000-0000-000000000001';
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
        return 'assets/logo/bni.png';
    }
  }
}

// --- DateTimePickerModal ---
class _DateTimePickerModal extends StatefulWidget {
  final DateTime selectedDate;
  final String? selectedTime;
  final String fieldId;
  final SupabaseBookingService bookingService;
  final Function(DateTime, String) onDateTimeChanged;
  final VoidCallback onConfirm;

  const _DateTimePickerModal({
    required this.selectedDate,
    required this.selectedTime,
    required this.fieldId,
    required this.bookingService,
    required this.onDateTimeChanged,
    required this.onConfirm,
  });

  @override
  State<_DateTimePickerModal> createState() => _DateTimePickerModalState();
}

class _DateTimePickerModalState extends State<_DateTimePickerModal> {
  late DateTime _selectedDate;
  String? _selectedTime;
  late DateTime _currentMonth;
  List<int> _bookedHours = [];
  bool _isLoading = true;

  final List<int> _timeSlots = List.generate(14, (index) => 8 + index);

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate;
    _selectedTime = widget.selectedTime;
    _currentMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    _fetchBookedHoursForDate(_selectedDate);
  }

  Future<void> _fetchBookedHoursForDate(DateTime date) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final hours =
          await widget.bookingService.getBookedHours(widget.fieldId, date);
      if (mounted) {
        setState(() {
          _bookedHours = hours;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
      _selectedTime = null; // Reset time when date changes
    });
    widget.onDateTimeChanged(date, ''); // Notify parent
    _fetchBookedHoursForDate(date);
  }

  void _onTimeSelected(String time) {
    setState(() {
      _selectedTime = time;
    });
    widget.onDateTimeChanged(_selectedDate, time);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20), topRight: Radius.circular(20))),
      child: Column(
        children: [
          // Handle
          Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2))),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCalendarSection(),
                  const SizedBox(height: 30),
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(DateFormat('MMMM yyyy', 'id_ID').format(_currentMonth),
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF211A2C))),
            Row(
              children: [
                IconButton(
                    onPressed: () => setState(() => _currentMonth = DateTime(
                        _currentMonth.year, _currentMonth.month - 1, 1)),
                    icon: const Icon(Icons.chevron_left)),
                IconButton(
                    onPressed: () => setState(() => _currentMonth = DateTime(
                        _currentMonth.year, _currentMonth.month + 1, 1)),
                    icon: const Icon(Icons.chevron_right)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
            children: ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab']
                .map((day) => Expanded(
                    child: Text(day,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7280)))))
                .toList()),
        const SizedBox(height: 10),
        _buildCalendarGrid(),
      ],
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth =
        DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDayOfMonth =
        DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday % 7;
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
            final isPast =
                date.isBefore(DateTime.now().subtract(const Duration(days: 1)));
            final isWeekend = date.weekday == DateTime.saturday ||
                date.weekday == DateTime.sunday;

            return Expanded(
              child: GestureDetector(
                onTap: isPast ? null : () => _onDateSelected(date),
                child: Container(
                  height: 40,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                      color: isSelected ? Colors.red : Colors.transparent,
                      borderRadius: BorderRadius.circular(8)),
                  child: Center(
                      child: Text(dayNumber.toString(),
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: isPast
                                  ? Colors.grey[400]
                                  : isSelected
                                      ? Colors.white
                                      : isWeekend
                                          ? Colors.red
                                          : Colors.black))),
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
        Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate),
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF211A2C))),
        const SizedBox(height: 8),
        const Text('Pilih waktu bermainmu',
            style: TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
        const SizedBox(height: 20),
        Row(children: [
          _buildStatusFilter(
              'Jadwal Kosong', const Color.fromARGB(255, 7, 204, 0), false),
          const SizedBox(width: 10),
          _buildStatusFilter('Sudah Dibooking', Colors.grey[600]!, false),
          const SizedBox(width: 10),
          _buildStatusFilter('Dipilih', Colors.yellow, true),
        ]),
        const SizedBox(height: 20),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _timeSlots.map((hour) {
              final time = '${hour.toString().padLeft(2, '0')}.00';
              final isBooked = _bookedHours.contains(hour);
              final isSelected = _selectedTime == time;

              Color backgroundColor, textColor;
              String text;

              if (isBooked) {
                backgroundColor = Colors.grey[600]!;
                textColor = Colors.white;
                text = 'Sudah Dibooking';
              } else if (isSelected) {
                backgroundColor = Colors.yellow;
                textColor = Colors.black;
                text = time;
              } else {
                backgroundColor = const Color.fromARGB(255, 7, 204, 0);
                textColor = Colors.black;
                text = time;
              }

              return GestureDetector(
                onTap: isBooked ? null : () => _onTimeSelected(time),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(text,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: textColor)),
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 30),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: _selectedTime != null ? widget.onConfirm : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _selectedTime != null
                  ? const Color.fromARGB(255, 0, 129, 0)
                  : Colors.grey[100],
              foregroundColor:
                  _selectedTime != null ? Colors.white : Colors.grey[400],
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: Text(_selectedTime != null
                ? 'Pesan Sekarang'
                : 'Pilih Tanggal & Waktu'),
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
          borderRadius: BorderRadius.circular(6)),
      child: Text(label,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isSelected
                  ? Colors.black
                  : (label == 'Jadwal Kosong' || label == 'Dipilih')
                      ? Colors.black
                      : Colors.white)),
    );
  }
}

// --- PaymentMethodModal ---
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
              topLeft: Radius.circular(20), topRight: Radius.circular(20))),
      child: Column(
        children: [
          Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Text('Pilih Metode Pembayaran',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
              ])),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Transfer Bank',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  const SizedBox(height: 12),
                  ..._bankMethods.map((method) => _buildPaymentOption(method)),
                  const SizedBox(height: 24),
                  const Text('E-Wallet',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  const SizedBox(height: 12),
                  ..._ewalletMethods
                      .map((method) => _buildPaymentOption(method)),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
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
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Pilih',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
      onTap: () => setState(() => _selectedPaymentMethod = method['name']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border.all(
                color: isSelected ? const Color(0xFF008100) : Colors.grey[300]!,
                width: 2),
            borderRadius: BorderRadius.circular(12),
            color: isSelected
                ? const Color(0xFF008100).withOpacity(0.1)
                : Colors.white),
        child: Row(
          children: [
            Image.asset(method['logo']!, width: 40, height: 40),
            const SizedBox(width: 16),
            Expanded(
                child: Text(method['name']!,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFF008100)
                            : Colors.black87))),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: isSelected
                          ? const Color(0xFF008100)
                          : Colors.grey[400]!,
                      width: 2),
                  color: isSelected
                      ? const Color(0xFF008100)
                      : Colors.transparent),
              child: isSelected
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
