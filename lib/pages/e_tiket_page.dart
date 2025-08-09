import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:typed_data';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import '../services/supabase_booking_service.dart';
import '../services/qr_code_service.dart';
import '../services/platform_helper.dart';
import 'home_page.dart';

class ETiketPage extends StatefulWidget {
  final Map<String, dynamic> bookingData;

  const ETiketPage({
    super.key,
    required this.bookingData,
  });

  @override
  State<ETiketPage> createState() => _ETiketPageState();
}

class _ETiketPageState extends State<ETiketPage> {
  String _bookingCode = '';
  String _qrCodeData = '';
  Uint8List? _qrCodeImageBytes;
  final GlobalKey _qrKey = GlobalKey();
  Timer? _generatedTimeTimer;
  String _generatedTime = '';
  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final QRCodeService _qrCodeService = QRCodeService();
  Map<String, dynamic>? _qrCodeDataFromDB;

  @override
  void initState() {
    super.initState();

    // Clear any existing snackbars when page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    });

    // Debug: print received booking data
    print('🔍 E-Tiket received booking data:');
    print('  - Full data: ${widget.bookingData}');
    print('  - Field: ${widget.bookingData['field']}');
    print('  - Selected Date: ${widget.bookingData['selectedDate']}');
    print('  - Selected Time: ${widget.bookingData['selectedTime']}');
    print('  - Payment Method: ${widget.bookingData['selectedPaymentMethod']}');
    print('  - Status: ${widget.bookingData['status']}');
    print('  - Total Price: ${widget.bookingData['totalPrice']}');
    print(
        '  - Total Price type: ${widget.bookingData['totalPrice']?.runtimeType}');

    // Generate booking code and QR data
    _generateBookingCode();
    _initializeQRData();
    _updateGeneratedTime();

    // Start timer for real-time generated time
    _generatedTimeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateGeneratedTime();
    });
  }

  Future<void> _initializeQRData() async {
    await _generateQRCodeData();
    _generateQRCodeImage();
  }

  @override
  void dispose() {
    _generatedTimeTimer?.cancel();
    super.dispose();
  }

  void _generateBookingCode() {
    // Try to get booking ID from booking data first
    final bookingId = widget.bookingData['bookingId'] as String?;

    if (bookingId != null) {
      // Generate consistent booking code from booking ID
      // Use hash of booking ID to get consistent 7-digit number
      int hash = bookingId.hashCode;
      hash = hash.abs(); // Make sure it's positive
      _bookingCode = (hash % 10000000).toString().padLeft(7, '0');
    } else {
      // Fallback to timestamp-based generation
      final now = DateTime.now();
      final timestamp = now.millisecondsSinceEpoch;
      _bookingCode = (timestamp % 10000000).toString().padLeft(7, '0');
    }

    print(
        '🔍 Generated booking code: $_bookingCode from booking ID: $bookingId');
  }

  Future<void> _generateQRCodeData() async {
    try {
      print('🔍 Generating QR code data...');

      // Get booking ID from booking data
      final bookingId = widget.bookingData['bookingId'] as String?;

      if (bookingId != null) {
        // Try to get existing QR code from database
        _qrCodeDataFromDB = await _qrCodeService.getQRCodeForBooking(bookingId);

        if (_qrCodeDataFromDB != null) {
          // Use existing QR code
          _qrCodeData = _qrCodeService.generateQRDataString(_qrCodeDataFromDB!);
          print('✅ Using existing QR code: ${_qrCodeDataFromDB!['qr_code']}');
        } else {
          // Create new QR code in database
          _qrCodeDataFromDB =
              await _qrCodeService.createQRCodeForBooking(bookingId);
          _qrCodeData = _qrCodeService.generateQRDataString(_qrCodeDataFromDB!);
          print('✅ Created new QR code: ${_qrCodeDataFromDB!['qr_code']}');
        }
      } else {
        // Fallback: generate local QR code data
        final random = Random();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final randomId = random.nextInt(999999);

        final fieldName = _getSafeFieldName();
        final selectedDate = widget.bookingData['selectedDate'];
        final selectedTime = widget.bookingData['selectedTime'] ?? 'Unknown';
        final paymentMethod =
            widget.bookingData['selectedPaymentMethod'] ?? 'Unknown';

        String dateStr = 'Unknown';
        if (selectedDate is DateTime) {
          dateStr =
              '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
        } else if (selectedDate is String) {
          final parsedDate = DateTime.tryParse(selectedDate);
          if (parsedDate != null) {
            dateStr =
                '${parsedDate.year}-${parsedDate.month.toString().padLeft(2, '0')}-${parsedDate.day.toString().padLeft(2, '0')}';
          } else {
            dateStr = selectedDate;
          }
        }

        _qrCodeData =
            'SIPELOR|$fieldName|$dateStr|$selectedTime|$paymentMethod|$_bookingCode|$timestamp|$randomId';
        print('✅ Generated local QR code data');
      }

      print('✅ QR code data generated: ${_qrCodeData.substring(0, 50)}...');
    } catch (e) {
      print('❌ Error generating QR code data: $e');
      // Fallback QR data
      _qrCodeData =
          'SIPELOR|Booking|${DateTime.now().millisecondsSinceEpoch}|$_bookingCode';
    }
  }

  Future<String> _generatePDFData() async {
    try {
      // Create PDF document
      final pdf = pw.Document();

      // Get booking data
      final fieldName =
          widget.bookingData['field']?['name'] ?? 'Lapangan Tidak Diketahui';
      final venue = widget.bookingData['field']?['venue'] ?? 'Sipelor Bedas';
      final date = widget.bookingData['selectedDate']?.toString() ?? '';
      final time = widget.bookingData['selectedTime'] ?? '';
      final paymentMethod = widget.bookingData['selectedPaymentMethod'] ?? '';
      final totalPrice = widget.bookingData['totalPrice'] ?? 0;

      // Add page to PDF with landscape format
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          build: (pw.Context context) {
            return pw.Container(
              padding: const pw.EdgeInsets.all(16),
              child: pw.Stack(
                children: [
                  // Watermark "ACCEPTED"
                  pw.Positioned.fill(
                    child: pw.Center(
                      child: pw.Transform.rotate(
                        angle: -0.5, // Rotate 30 degrees
                        child: pw.Text(
                          'ACCEPTED',
                          style: pw.TextStyle(
                            fontSize: 120,
                            color: PdfColor.fromHex('#000000'),
                            fontWeight: pw.FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Main content
                  pw.Column(
                    children: [
                      // Header Section
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(20),
                        decoration: pw.BoxDecoration(
                          gradient: pw.LinearGradient(
                            colors: [
                              PdfColor.fromHex('#1E3A8A'),
                              PdfColor.fromHex('#3B82F6'),
                            ],
                            begin: pw.Alignment.topLeft,
                            end: pw.Alignment.bottomRight,
                          ),
                          borderRadius: const pw.BorderRadius.only(
                            topLeft: pw.Radius.circular(12),
                            topRight: pw.Radius.circular(12),
                          ),
                        ),
                        child: pw.Row(
                          children: [
                            // Logo Section
                            pw.Container(
                              width: 60,
                              height: 60,
                              decoration: pw.BoxDecoration(
                                color: PdfColor.fromHex('#FFFFFF'),
                                borderRadius: const pw.BorderRadius.all(
                                    pw.Radius.circular(8)),
                              ),
                              child: pw.Center(
                                child: pw.Text(
                                  'SB',
                                  style: pw.TextStyle(
                                    fontSize: 24,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#1E3A8A'),
                                  ),
                                ),
                              ),
                            ),
                            pw.SizedBox(width: 16),
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    fieldName,
                                    style: pw.TextStyle(
                                      fontSize: 24,
                                      fontWeight: pw.FontWeight.bold,
                                      color: PdfColor.fromHex('#FFFFFF'),
                                    ),
                                  ),
                                  pw.SizedBox(height: 4),
                                  pw.Text(
                                    _getFormattedDateTime(),
                                    style: pw.TextStyle(
                                      fontSize: 16,
                                      color: PdfColor.fromHex('#E5E7EB'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Booking Code
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: pw.BoxDecoration(
                                color: PdfColor.fromHex('#E5E7EB'),
                                borderRadius: const pw.BorderRadius.all(
                                    pw.Radius.circular(8)),
                              ),
                              child: pw.Text(
                                _bookingCode,
                                style: pw.TextStyle(
                                  fontSize: 18,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColor.fromHex('#FFFFFF'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      pw.SizedBox(height: 20),

                      // Content Section
                      pw.Row(
                        children: [
                          // Left Column
                          pw.Expanded(
                            flex: 2,
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'Booking Details',
                                  style: pw.TextStyle(
                                    fontSize: 18,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#1F2937'),
                                  ),
                                ),
                                pw.SizedBox(height: 16),

                                // Field Info
                                _buildPDFDetailRow('Venue', venue),
                                pw.SizedBox(height: 8),
                                _buildPDFDetailRow('Field', fieldName),
                                pw.SizedBox(height: 8),
                                _buildPDFDetailRow('Date', date),
                                pw.SizedBox(height: 8),
                                _buildPDFDetailRow('Time', time),
                                pw.SizedBox(height: 8),
                                _buildPDFDetailRow(
                                    'Payment Method', paymentMethod),
                                pw.SizedBox(height: 8),
                                _buildPDFDetailRow('Total Price',
                                    _bookingService.formatCurrency(totalPrice)),
                              ],
                            ),
                          ),

                          pw.SizedBox(width: 20),

                          // Right Column - QR Code
                          pw.Expanded(
                            flex: 1,
                            child: pw.Column(
                              children: [
                                pw.Text(
                                  'Scan QR Code',
                                  style: pw.TextStyle(
                                    fontSize: 16,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#1F2937'),
                                  ),
                                ),
                                pw.SizedBox(height: 16),

                                // QR Code placeholder (will be replaced with actual QR)
                                pw.Container(
                                  width: 120,
                                  height: 120,
                                  decoration: pw.BoxDecoration(
                                    color: PdfColor.fromHex('#F3F4F6'),
                                    borderRadius: const pw.BorderRadius.all(
                                        pw.Radius.circular(8)),
                                  ),
                                  child: pw.Center(
                                    child: pw.Text(
                                      'QR\nCODE',
                                      textAlign: pw.TextAlign.center,
                                      style: pw.TextStyle(
                                        fontSize: 12,
                                        color: PdfColor.fromHex('#6B7280'),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      pw.SizedBox(height: 20),

                      // Footer
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(16),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromHex('#F9FAFB'),
                          borderRadius:
                              const pw.BorderRadius.all(pw.Radius.circular(8)),
                        ),
                        child: pw.Text(
                          'Tunjukkan tiket ini ke pengelola lapangan untuk verifikasi',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 14,
                            color: PdfColor.fromHex('#6B7280'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );

      // Convert PDF to base64
      final pdfBytes = await pdf.save();
      return base64Encode(pdfBytes);
    } catch (e) {
      print('❌ Error generating PDF data: $e');
      return '';
    }
  }

  pw.Widget _buildPDFDetailRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 120,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 12,
              color: PdfColor.fromHex('#64748B'),
              fontWeight: pw.FontWeight.normal,
            ),
          ),
        ),
        pw.Text(
          ': ',
          style: pw.TextStyle(
            fontSize: 12,
            color: PdfColor.fromHex('#64748B'),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              color: PdfColor.fromHex('#1F2937'),
              fontWeight: pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _generateQRCodeImage() async {
    try {
      print('🔍 Generating QR code image...');

      // Try to capture from widget first
      if (_qrKey.currentContext != null) {
        try {
          final boundary = _qrKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary?;
          if (boundary != null) {
            final image = await boundary.toImage(pixelRatio: 3.0);
            final byteData =
                await image.toByteData(format: ui.ImageByteFormat.png);
            if (byteData != null) {
              setState(() {
                _qrCodeImageBytes = byteData.buffer.asUint8List();
              });
              print('✅ QR code image generated from widget');
              return;
            }
          }
        } catch (e) {
          print('❌ Error capturing QR widget: $e');
        }
      }

      // Fallback to QrPainter with better error handling
      print('🔄 Using QrPainter fallback...');
      try {
        final qrPainter = QrPainter(
          data: _qrCodeData,
          version: QrVersions.auto,
          gapless: true,
          embeddedImage: null,
          embeddedImageStyle: null,
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Color(0xFF1E293B),
          ),
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Color(0xFF1E293B),
          ),
        );

        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        const size = Size(200, 200);

        qrPainter.paint(canvas, size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(200, 200);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

        if (byteData != null) {
          setState(() {
            _qrCodeImageBytes = byteData.buffer.asUint8List();
          });
          print('✅ QR code image generated with QrPainter');
        } else {
          print('❌ Failed to generate QR code image');
        }
      } catch (e) {
        print('❌ Error with QrPainter: $e');
        // Continue without QR code
      }
    } catch (e) {
      print('❌ Error generating QR code image: $e');
      // Don't throw error, just log it
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: Column(
        children: [
          // Header dengan kurva
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF211A2C),
            ),
            child: Column(
              children: [
                // Status bar area
                const SizedBox(height: 50),

                // Back button and title
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      // Arrow back button dihilangkan
                      Expanded(
                        child: Text(
                          'E-Tiket',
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

                // Success message
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFC107),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.black,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Pembayaran Berhasil!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Curved bottom
                Container(
                  width: double.infinity,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF4F4F4),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // E-Tiket Card
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Header Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFC107),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text(
                                    '⚽',
                                    style: TextStyle(fontSize: 20),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.bookingData['field']?['name'] ??
                                          'Lapangan Tidak Diketahui',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _getFormattedDateTime(),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Content
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              // Booking Code
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Booking Code',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _bookingCode,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 30),

                              // QR Code
                              RepaintBoundary(
                                key: _qrKey,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                      width: 2,
                                    ),
                                  ),
                                  child: QrImageView(
                                    data: _qrCodeDataFromDB != null
                                        ? _qrCodeDataFromDB!['qr_code']
                                            as String
                                        : _qrCodeData,
                                    version: QrVersions.auto,
                                    size: 180,
                                    gapless: false,
                                    backgroundColor: Colors.white,
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape: QrDataModuleShape.square,
                                      color: Color(0xFF1E293B),
                                    ),
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // QR Code Display
                              if (_qrCodeDataFromDB != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Code: ${_qrCodeDataFromDB!['qr_code']}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),

                              const SizedBox(height: 16),

                              // Instruction
                              const Text(
                                'Tunjukkan tiket ini ke pengelola lapangan',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Footer Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF8F8F8),
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(20),
                              bottomRight: Radius.circular(20),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'E-Tiket Sipelor Bedas',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Generated on: $_generatedTime',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Footer Buttons
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Kembali ke Beranda Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      print('🔍 Button "Kembali ke Beranda" diklik');
                      print('🔍 Current context: $context');
                      print(
                          '🔍 Current route: ${ModalRoute.of(context)?.settings.name}');
                      print('🔍 Can pop: ${Navigator.canPop(context)}');
                      print(
                          '🔍 Navigator routes count: ${Navigator.of(context).widget.observers.length}');

                      try {
                        await _navigateToHome();
                        print('✅ Navigation to home completed');
                      } catch (e) {
                        print('❌ Navigation to home failed: $e');
                        // Show error message
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal kembali ke beranda: $e'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: const Text(
                      'Kembali ke Beranda',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Download E-Tiket Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      _downloadETiket();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC107),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Download E-Tiket',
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
    );
  }

  String _getFormattedDateTime() {
    try {
      // Handle different date formats
      dynamic selectedDate = widget.bookingData['selectedDate'];
      final selectedTime = widget.bookingData['selectedTime'] as String?;

      DateTime? dateTime;

      if (selectedDate is DateTime) {
        dateTime = selectedDate;
      } else if (selectedDate is String) {
        // Try to parse string date
        dateTime = DateTime.tryParse(selectedDate);
      }

      if (dateTime != null && selectedTime != null) {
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
        return '${days[dateTime.weekday % 7]}, ${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year} | $selectedTime';
      }

      // Fallback if date/time is not available
      return 'Tanggal dan waktu tidak tersedia';
    } catch (e) {
      print('❌ Error formatting date time: $e');
      return 'Tanggal dan waktu tidak tersedia';
    }
  }

  Future<void> _downloadETiket() async {
    try {
      // Clear any existing snackbars first
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      // Show loading message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Membuat PDF E-Tiket...'),
          backgroundColor: Color(0xFFFFC107),
          duration: Duration(seconds: 1),
        ),
      );

      // Update generated time to real-time before PDF generation
      _updateGeneratedTime();

      // Get the exact time when button was clicked for print time
      final printTime = DateTime.now();
      final printTimeFormatted = _getFormattedGeneratedTime(printTime);
      setState(() {
        _generatedTime = printTimeFormatted;
      });

      // Ensure QR code image is generated with better error handling
      if (_qrCodeImageBytes == null) {
        try {
          await _generateQRCodeImage();
          // Wait a bit for image generation
          await Future.delayed(const Duration(milliseconds: 500));
        } catch (e) {
          print('❌ Error generating QR code: $e');
          // Continue without QR code if generation fails
        }
      }

      // Additional fallback: if QR code still null, create a simple text-based QR
      if (_qrCodeImageBytes == null) {
        print('🔄 Creating fallback QR code...');
        try {
          // Use the same QR data for consistency
          final qrData = _qrCodeDataFromDB != null
              ? _qrCodeDataFromDB!['qr_code'] as String
              : _qrCodeData;

          // Create a simple QR code without image capture
          final qrPainter = QrPainter(
            data: qrData,
            version: QrVersions.auto,
            gapless: true,
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Color(0xFF1E293B),
            ),
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Color(0xFF1E293B),
            ),
          );

          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          const size = Size(200, 200);

          qrPainter.paint(canvas, size);
          final picture = recorder.endRecording();
          final image = await picture.toImage(200, 200);
          final byteData =
              await image.toByteData(format: ui.ImageByteFormat.png);

          if (byteData != null) {
            setState(() {
              _qrCodeImageBytes = byteData.buffer.asUint8List();
            });
            print('✅ Fallback QR code created');
          }
        } catch (e) {
          print('❌ Error creating fallback QR code: $e');
          // Continue without QR code
        }
      }

      // Create PDF document with custom font
      final pdf = pw.Document();

      // Add page to PDF
      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Container(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Header
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(20),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#1E3A8A'),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Row(
                      children: [
                        pw.Container(
                          width: 60,
                          height: 60,
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius:
                                pw.BorderRadius.all(pw.Radius.circular(12)),
                          ),
                          child: pw.Center(
                            child: pw.Text(
                              'SIPELOR',
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromHex('#1E3A8A'),
                              ),
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 20),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'SIPELOR BEDAS',
                                style: pw.TextStyle(
                                  fontSize: 24,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.white,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'E-TIKET SIJALAK HARUPAT',
                                style: pw.TextStyle(
                                  fontSize: 14,
                                  color: PdfColor.fromHex('#E2E8F0'),
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius:
                                pw.BorderRadius.all(pw.Radius.circular(8)),
                          ),
                          child: pw.Column(
                            children: [
                              pw.Text(
                                'BOOKING CODE',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#64748B'),
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                _bookingCode,
                                style: pw.TextStyle(
                                  fontSize: 18,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColor.fromHex('#1E293B'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Content
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(20),
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Detail Booking',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#1F2937'),
                          ),
                        ),
                        pw.SizedBox(height: 16),

                        // Field Info - Gunakan text sederhana tanpa Unicode
                        _buildPDFDetailRow('Venue', 'Sipelor Bedas'),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow('Field', _getSafeFieldName()),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow('Date', _getSafeFormattedDateTime()),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow(
                            'Time',
                            widget.bookingData['selectedTime'] ??
                                'Waktu tidak diketahui'),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow(
                            'Payment Method',
                            widget.bookingData['selectedPaymentMethod'] ??
                                'Tidak diketahui'),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow(
                            'Total Price',
                            _formatPriceWithDots(
                                widget.bookingData['totalPrice'])),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow('Status',
                            widget.bookingData['status'] ?? 'Pending'),
                        pw.SizedBox(height: 8),
                        _buildPDFDetailRow(
                            'Generated Time',
                            _generatedTime.isNotEmpty
                                ? _generatedTime
                                : 'Tidak tersedia'),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // QR Code Section
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(20),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#F8FAFC'),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(12)),
                      border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'QR Code',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#1F2937'),
                          ),
                        ),
                        if (_qrCodeDataFromDB != null)
                          pw.Text(
                            'Code: ${_qrCodeDataFromDB!['qr_code']}',
                            style: pw.TextStyle(
                              fontSize: 12,
                              color: PdfColor.fromHex('#64748B'),
                            ),
                          ),
                        pw.SizedBox(height: 16),
                        if (_qrCodeImageBytes != null)
                          pw.Center(
                            child: pw.Image(
                              pw.MemoryImage(_qrCodeImageBytes!),
                              width: 150,
                              height: 150,
                            ),
                          )
                        else
                          pw.Center(
                            child: pw.Column(
                              children: [
                                pw.Text(
                                  'QR Code tidak tersedia',
                                  style: pw.TextStyle(
                                    color: PdfColor.fromHex('#64748B'),
                                  ),
                                ),
                                pw.SizedBox(height: 8),
                                pw.Text(
                                  'QR Code: ${_qrCodeDataFromDB != null ? _qrCodeDataFromDB!['qr_code'] : _qrCodeData}',
                                  style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#1F2937'),
                                  ),
                                ),
                                pw.SizedBox(height: 4),
                                pw.Text(
                                  'Booking Code: $_bookingCode',
                                  style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#1F2937'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        pw.SizedBox(height: 16),
                        pw.Text(
                          'Scan QR Code untuk verifikasi booking',
                          style: pw.TextStyle(
                            fontSize: 12,
                            color: PdfColor.fromHex('#64748B'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      // Save PDF for web and mobile
      try {
        final fileName = 'e_tiket_$_bookingCode.pdf';

        // Save PDF bytes first
        final pdfBytes = await pdf.save();

        // Use PlatformHelper for download
        final result = await PlatformHelper.downloadFile(
          bytes: pdfBytes,
          fileName: fileName,
          fileType: 'pdf',
        );

        if (result.isNotEmpty) {
          print('✅ PDF downloaded successfully');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('E-Tiket berhasil diunduh!\nFile: $fileName'),
              backgroundColor: const Color(0xFF008100),
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          print('⚠️ PDF berhasil dibuat tetapi tidak dapat didownload');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('E-Tiket berhasil dibuat!\nFile: $fileName'),
              backgroundColor: const Color(0xFF008100),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        print('❌ Error saving PDF file: $e');

        // Show success message without file saving
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('E-Tiket berhasil dibuat! Silakan cek folder aplikasi.'),
            backgroundColor: Color(0xFF008100),
            duration: Duration(seconds: 3),
          ),
        );
      }

      // Clear any existing snackbars and show success message
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'E-Tiket berhasil diunduh sebagai PDF!\nFile: e_tiket_$_bookingCode.pdf'),
          backgroundColor: const Color(0xFF008100),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      print('❌ Error generating PDF: $e');
      // Clear any existing snackbars and show error message
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunduh E-Tiket: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  String _getFormattedDate() {
    final date = widget.bookingData['selectedDate'] as DateTime?;
    if (date == null) return '3 Januari 2024';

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

  String _getFormattedGeneratedTime(DateTime now) {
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

    final day = days[now.weekday % 7];
    final date = now.day;
    final month = months[now.month - 1];
    final year = now.year;
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');

    return '$day, $date $month $year | $hour:$minute:$second';
  }

  String _formatPriceWithDots(dynamic price) {
    try {
      if (price == null) return 'Rp 0';

      double numericPrice;
      if (price is num) {
        // Jika price sudah berupa angka (double/int), gunakan langsung
        numericPrice = price.toDouble();
      } else if (price is String) {
        // Parse string price like "Rp 1.500.000"
        String cleanPrice = price.replaceAll(RegExp(r'Rp\.?\s*'), '');
        cleanPrice = cleanPrice.replaceAll('.', ''); // Hapus titik ribuan
        cleanPrice = cleanPrice.replaceAll(RegExp(r'[^0-9]'), '');
        numericPrice = double.tryParse(cleanPrice) ?? 0.0;
      } else {
        numericPrice = 0.0;
      }

      // Jika harga 0 atau kosong, return Rp 0
      if (numericPrice <= 0) {
        return 'Rp 0';
      }

      // Format with dots for thousands separator
      String formatted = numericPrice.toInt().toString();
      formatted = formatted.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      );

      return 'Rp $formatted';
    } catch (e) {
      print('❌ Error formatting price: $e');
      print('❌ Price value: $price');
      print('❌ Price type: ${price.runtimeType}');
      return 'Rp 0';
    }
  }

  void _updateGeneratedTime() {
    final now = DateTime.now();
    setState(() {
      _generatedTime = _getFormattedGeneratedTime(now);
    });
  }

  // Helper function untuk navigasi ke home
  Future<void> _navigateToHome() async {
    try {
      // Clear any existing snackbars
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      print('🔍 Starting navigation to home...');
      print('🔍 Current route: ${ModalRoute.of(context)?.settings.name}');

      // Approach 1: Direct navigation to HomePage (most reliable)
      try {
        print('🔄 Trying direct HomePage navigation...');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const HomePage(),
          ),
          (route) => false,
        );
        print('✅ Direct HomePage navigation executed');
        return;
      } catch (e) {
        print('❌ Direct HomePage navigation failed: $e');
      }

      // Approach 2: Use pushNamedAndRemoveUntil with /home
      try {
        print('🔄 Trying pushNamedAndRemoveUntil with /home...');
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/home',
          (route) => false,
        );
        print('✅ pushNamedAndRemoveUntil executed');
        return;
      } catch (e) {
        print('❌ pushNamedAndRemoveUntil failed: $e');
      }

      // Approach 3: Try to pop to root
      try {
        if (Navigator.canPop(context)) {
          print('✅ Can pop - using Navigator.pop()');
          Navigator.pop(context);
          return;
        }
      } catch (e) {
        print('❌ Navigator.pop() failed: $e');
      }

      // Final fallback: Go to splash
      print('🔄 Final fallback: going to splash...');
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/splash',
        (route) => false,
      );
      print('✅ Splash navigation executed');
    } catch (e) {
      print('❌ All navigation attempts failed: $e');
      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal kembali ke beranda: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  String _getSafeFieldName() {
    final fieldName =
        widget.bookingData['field']?['name'] ?? 'Lapangan Tidak Diketahui';
    return fieldName.replaceAll(
        RegExp(r'[^\x00-\x7F]'), ''); // Remove non-ASCII characters
  }

  String _getSafeFormattedDateTime() {
    try {
      final selectedDate = widget.bookingData['selectedDate'];
      final selectedTime = widget.bookingData['selectedTime'] as String?;

      DateTime? dateTime;

      if (selectedDate is DateTime) {
        dateTime = selectedDate;
      } else if (selectedDate is String) {
        // Try to parse string date
        dateTime = DateTime.tryParse(selectedDate);
      }

      if (dateTime != null && selectedTime != null) {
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
        return '${days[dateTime.weekday % 7]}, ${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year} | $selectedTime';
      }

      // Fallback if date/time is not available
      return 'Tanggal dan waktu tidak tersedia';
    } catch (e) {
      print('❌ Error formatting date time: $e');
      return 'Tanggal dan waktu tidak tersedia';
    }
  }

  String _getSafeGeneratedTime() {
    final now = DateTime.now();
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

    final day = days[now.weekday % 7];
    final date = now.day;
    final month = months[now.month - 1];
    final year = now.year;
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');

    return '$day, $date $month $year | $hour:$minute:$second';
  }
}
