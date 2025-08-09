import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'platform_helper.dart';

class PdfExportService {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final DateFormat _monthFormat = DateFormat('MMMM yyyy', 'id_ID');
  final DateFormat _dayFormat = DateFormat('EEEE, dd MMMM yyyy', 'id_ID');

  // Modern color palette - soft and elegant
  final PdfColor _primaryColor = PdfColor.fromInt(0xFF2E7D32); // Soft green
  final PdfColor _secondaryColor = PdfColor.fromInt(0xFF1976D2); // Soft blue
  final PdfColor _accentColor = PdfColor.fromInt(0xFF4CAF50); // Light green
  final PdfColor _textColor = PdfColor.fromInt(0xFF424242); // Dark gray
  final PdfColor _lightGray = PdfColor.fromInt(0xFFF5F5F5); // Very light gray
  final PdfColor _borderColor = PdfColor.fromInt(0xFFE0E0E0); // Light border

  Future<String> exportLaporanPDF({
    required String fileName,
    required String period,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, dynamic> statistics,
    required int totalUsers,
    required List<Map<String, dynamic>> bookings,
    required dynamic targetService,
  }) async {
    try {
      final reportData = {
        'totalRevenue': statistics['totalRevenue'] ?? 0.0,
        'totalBookings': statistics['totalBookings'] ?? 0,
        'completedBookings': statistics['completedBookings'] ?? 0,
        'cancelledBookings': statistics['cancelledBookings'] ?? 0,
        'pendingBookings': statistics['pendingBookings'] ?? 0,
        'totalUsers': totalUsers,
        'bookingsList': bookings,
        'targetRevenue': targetService.yearlyTarget ?? 0.0,
        'currentRevenue': targetService.currentRevenue ?? 0.0,
      };

      return await generateModernReport(
        reportData: reportData,
        period: period,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      print('❌ Error exporting PDF laporan: $e');
      rethrow;
    }
  }

  Future<String> generateModernReport({
    required Map<String, dynamic> reportData,
    required String period,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final pdf = pw.Document();

    // Gunakan Page tunggal untuk menghindari TooManyPagesException
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(period),
            pw.SizedBox(height: 15),
            _buildSummarySection(reportData, period),
            pw.SizedBox(height: 15),
            _buildTargetSection(reportData),
            pw.SizedBox(height: 15),
            _buildRevenueSection(reportData),
            pw.SizedBox(height: 15),
            _buildBookingDetailsSection(reportData, period),
          ],
        ),
      ),
    );

    // Save PDF - Gunakan pendekatan yang berbeda untuk web dan desktop
    try {
      // Generate PDF bytes
      final pdfBytes = await pdf.save();

      // Gunakan path yang sangat sederhana dan aman
      final fileName =
          'Laporan_Pendapatan_${period.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf';

      String? savedPath;

      // Coba simpan di direktori temporary sistem terlebih dahulu
      try {
        final tempDir = Directory.systemTemp;
        final tempFile = File('${tempDir.path}/$fileName');
        await tempFile.writeAsBytes(pdfBytes);

        savedPath = tempFile.path;
        print('✅ PDF berhasil disimpan di temporary: $savedPath');

        // Buka file secara otomatis
        await OpenFile.open(tempFile.path);
      } catch (e) {
        print('ℹ️ Fallback: Mencoba download melalui browser...');

        // Gunakan PlatformHelper untuk download
        try {
          final result = await PlatformHelper.downloadFile(
            bytes: pdfBytes,
            fileName: fileName,
            fileType: 'pdf',
          );

          if (result.isNotEmpty) {
            print('✅ PDF berhasil didownload');
            return result;
          } else {
            print('⚠️ PDF berhasil dibuat tetapi tidak dapat didownload');
            return '';
          }
        } catch (e2) {
          print('❌ Gagal download: $e2');
          print('⚠️ PDF berhasil dibuat tetapi tidak dapat didownload');
          return '';
        }
      }

      return savedPath ?? '';
    } catch (e) {
      print('❌ Error saving PDF: $e');
      return '';
    }
  }

  pw.Widget _buildHeader(String period) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [_primaryColor, _secondaryColor],
          begin: pw.Alignment.topLeft,
          end: pw.Alignment.bottomRight,
        ),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Text(
                  'SPORT',
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DINAS PEMUDA DAN OLAHRAGA',
                      style: pw.TextStyle(
                        fontSize: 18,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'KABUPATEN BANDUNG',
                      style: pw.TextStyle(
                        fontSize: 16,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'LAPORAN PENDAPATAN',
                      style: pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(20)),
            ),
            child: pw.Text(
              'Periode: $period',
              style: pw.TextStyle(
                fontSize: 12,
                color: _primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummarySection(
      Map<String, dynamic> reportData, String period) {
    final totalRevenue = reportData['totalRevenue'] ?? 0.0;
    final totalBookings = reportData['totalBookings'] ?? 0;
    final targetRevenue = reportData['targetRevenue'] ?? 0.0;
    final achievementPercentage =
        targetRevenue > 0 ? (totalRevenue / targetRevenue * 100) : 0.0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: _lightGray,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Ringkasan Pendapatan',
            style: pw.TextStyle(
              fontSize: 16,
              color: _textColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildSummaryCard(
                  'Total Pendapatan',
                  _formatCurrency(totalRevenue),
                  _primaryColor,
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildSummaryCard(
                  'Total Booking',
                  totalBookings.toString(),
                  _secondaryColor,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              border: pw.Border.all(color: _borderColor),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Target vs Pencapaian',
                  style: pw.TextStyle(
                    fontSize: 14,
                    color: _textColor,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        'Target: ${_formatCurrency(targetRevenue)}',
                        style: pw.TextStyle(
                          fontSize: 12,
                          color: _textColor,
                        ),
                      ),
                    ),
                    pw.Text(
                      'Pencapaian: ${achievementPercentage.toStringAsFixed(1)}%',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: achievementPercentage >= 100
                            ? _primaryColor
                            : _secondaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          _buildStatusStatistics(reportData),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryCard(String title, String value, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              color: _textColor,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 18,
              color: color,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTargetSection(Map<String, dynamic> reportData) {
    final targetRevenue = reportData['targetRevenue'] ?? 0.0;
    final currentRevenue = reportData['totalRevenue'] ?? 0.0;
    final lastMonthRevenue = reportData['lastMonthRevenue'] ?? 0.0;
    final growthPercentage = lastMonthRevenue > 0
        ? ((currentRevenue - lastMonthRevenue) / lastMonthRevenue * 100)
        : 0.0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Target Pendapatan',
            style: pw.TextStyle(
              fontSize: 16,
              color: _textColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Target Bulanan',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: _textColor,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _formatCurrency(targetRevenue),
                      style: pw.TextStyle(
                        fontSize: 16,
                        color: _primaryColor,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Pertumbuhan vs Bulan Lalu',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: _textColor,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${growthPercentage >= 0 ? '+' : ''}${growthPercentage.toStringAsFixed(1)}%',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: growthPercentage >= 0
                            ? _primaryColor
                            : PdfColor.fromInt(0xFFE57373),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildRevenueSection(Map<String, dynamic> reportData) {
    final todayRevenue = reportData['todayRevenue'] ?? 0.0;
    final weekRevenue = reportData['weekRevenue'] ?? 0.0;
    final monthRevenue = reportData['monthRevenue'] ?? 0.0;
    final yearRevenue = reportData['yearRevenue'] ?? 0.0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Total Pendapatan Bulanan',
            style: pw.TextStyle(
              fontSize: 16,
              color: _textColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.GridView(
            crossAxisCount: 2,
            childAspectRatio: 2.5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildRevenueCard(
                  'Hari Ini', _formatCurrency(todayRevenue), _accentColor),
              _buildRevenueCard(
                  'Minggu Ini', _formatCurrency(weekRevenue), _secondaryColor),
              _buildRevenueCard(
                  'Bulan Ini', _formatCurrency(monthRevenue), _primaryColor),
              _buildRevenueCard('Tahun Ini', _formatCurrency(yearRevenue),
                  PdfColor.fromInt(0xFF9C27B0)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildRevenueCard(String period, String amount, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text(
            period,
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColors.white,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            amount,
            style: pw.TextStyle(
              fontSize: 14,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildBookingDetailsSection(
      Map<String, dynamic> reportData, String period) {
    final bookings = reportData['bookingsList'] ?? [];

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Detail Rincian Pemesanan',
            style: pw.TextStyle(
              fontSize: 16,
              color: _textColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          if (bookings.length > 20) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFFFF3CD),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                border: pw.Border.all(color: PdfColor.fromInt(0xFFFFEAA7)),
              ),
              child: pw.Text(
                'Menampilkan 20 data teratas dari ${bookings.length} total booking',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColor.fromInt(0xFF856404),
                ),
              ),
            ),
            pw.SizedBox(height: 8),
          ],
          if (bookings.isNotEmpty) ...[
            _buildModernTable(bookings),
          ] else ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: _lightGray,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Center(
                child: pw.Text(
                  'Tidak ada data pemesanan untuk periode ini',
                  style: pw.TextStyle(
                    fontSize: 14,
                    color: _textColor,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildModernTable(List<dynamic> bookings) {
    // Batasi jumlah booking yang ditampilkan untuk menghindari terlalu banyak halaman
    final limitedBookings =
        bookings.take(20).toList(); // Maksimal 20 booking untuk satu halaman

    return pw.Table(
      border: pw.TableBorder.all(
        color: _borderColor,
        width: 0.5,
      ),
      columnWidths: const {
        0: pw.FixedColumnWidth(25), // No
        1: pw.FixedColumnWidth(60), // Tanggal
        2: pw.FixedColumnWidth(80), // Lapangan
        3: pw.FixedColumnWidth(60), // Waktu
        4: pw.FixedColumnWidth(80), // Total Harga
        5: pw.FixedColumnWidth(60), // Status
        6: pw.FixedColumnWidth(80), // Nama Pemesan
      },
      children: [
        // Header
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: _primaryColor,
          ),
          children: [
            _buildTableHeader('No'),
            _buildTableHeader('Tanggal'),
            _buildTableHeader('Lapangan'),
            _buildTableHeader('Waktu'),
            _buildTableHeader('Total Harga'),
            _buildTableHeader('Status'),
            _buildTableHeader('Pemesan'),
          ],
        ),
        // Data rows
        ...limitedBookings.asMap().entries.map((entry) {
          final index = entry.key;
          final booking = entry.value;

          return pw.TableRow(
            children: [
              _buildTableCell('${index + 1}'),
              _buildTableCell(_formatDate(booking['booking_date'])),
              _buildTableCell(booking['field_name'] ?? 'Tidak diketahui'),
              _buildTableCell(booking['time_slot'] ?? 'Tidak diketahui'),
              _buildTableCell(_formatCurrency(booking['total_price'] ?? 0)),
              _buildStatusCell(booking['status']),
              _buildTableCell(
                  booking['profiles']?['name'] ?? 'Tidak diketahui'),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildTableCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          color: _textColor,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildStatusCell(String status) {
    PdfColor color;
    String text;

    switch (status.toLowerCase()) {
      case 'completed':
        color = _primaryColor; // Hijau
        text = 'Selesai';
        break;
      case 'confirmed':
        color = _secondaryColor; // Biru
        text = 'Dikonfirmasi';
        break;
      case 'pending':
        color = PdfColor.fromInt(0xFFFF9800); // Orange
        text = 'Menunggu Konfirmasi';
        break;
      case 'cancelled':
        color = PdfColor.fromInt(0xFFE57373); // Merah
        text = 'Dibatalkan';
        break;
      default:
        color = PdfColor.fromInt(0xFF9E9E9E); // Abu-abu
        text = 'Tidak Diketahui';
        break;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(4),
      margin: const pw.EdgeInsets.all(4),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8,
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return 'Rp 0';
    final number =
        amount is num ? amount : double.tryParse(amount.toString()) ?? 0;
    return 'Rp ${number.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Tidak diketahui';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return 'Tidak diketahui';
    }
  }

  pw.Widget _buildStatusStatistics(Map<String, dynamic> reportData) {
    final bookings = reportData['bookingsList'] ?? [];

    // Hitung statistik status
    int pendingCount = 0;
    int confirmedCount = 0;
    int completedCount = 0;
    int cancelledCount = 0;

    for (final booking in bookings) {
      final status = (booking['status'] ?? '').toString().toLowerCase();
      switch (status) {
        case 'pending':
          pendingCount++;
          break;
        case 'confirmed':
          confirmedCount++;
          break;
        case 'completed':
          completedCount++;
          break;
        case 'cancelled':
          cancelledCount++;
          break;
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Statistik Status Booking',
            style: pw.TextStyle(
              fontSize: 14,
              color: _textColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.GridView(
            crossAxisCount: 2,
            childAspectRatio: 3.0,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildStatusCard('Menunggu Konfirmasi', pendingCount.toString(),
                  PdfColor.fromInt(0xFFFF9800)),
              _buildStatusCard(
                  'Dikonfirmasi', confirmedCount.toString(), _secondaryColor),
              _buildStatusCard(
                  'Selesai', completedCount.toString(), _primaryColor),
              _buildStatusCard('Dibatalkan', cancelledCount.toString(),
                  PdfColor.fromInt(0xFFE57373)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildStatusCard(String title, String count, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            count,
            style: pw.TextStyle(
              fontSize: 12,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Method untuk export users
  Future<String> exportUsers(List<Map<String, dynamic>> users) async {
    final pdf = pw.Document();

    // Gunakan Page tunggal untuk menghindari TooManyPagesException
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildUserReportHeader(users),
            pw.SizedBox(height: 15),
            _buildUserTable(users),
          ],
        ),
      ),
    );

    // Save PDF - Gunakan pendekatan yang berbeda untuk web dan desktop
    try {
      // Generate PDF bytes
      final pdfBytes = await pdf.save();

      // Gunakan path yang sangat sederhana dan aman
      final fileName =
          'Daftar_Users_${DateTime.now().millisecondsSinceEpoch}.pdf';

      String? savedPath;

      // Coba simpan di direktori temporary sistem terlebih dahulu
      try {
        final tempDir = Directory.systemTemp;
        final tempFile = File('${tempDir.path}/$fileName');
        await tempFile.writeAsBytes(pdfBytes);

        savedPath = tempFile.path;
        print('✅ PDF Users berhasil disimpan di temporary: $savedPath');

        // Buka file secara otomatis
        await OpenFile.open(tempFile.path);
      } catch (e) {
        print('ℹ️ Fallback: Mencoba download Users melalui browser...');

        // Gunakan PlatformHelper untuk download
        try {
          final result = await PlatformHelper.downloadFile(
            bytes: pdfBytes,
            fileName: fileName,
            fileType: 'pdf',
          );

          if (result.isNotEmpty) {
            print('✅ PDF Users berhasil didownload');
            return result;
          } else {
            print('⚠️ PDF Users berhasil dibuat tetapi tidak dapat didownload');
            return '';
          }
        } catch (e2) {
          print('❌ Gagal download Users: $e2');
          print('⚠️ PDF Users berhasil dibuat tetapi tidak dapat didownload');
          return '';
        }
      }

      return savedPath ?? '';
    } catch (e) {
      print('❌ Error saving PDF Users: $e');
      return '';
    }
  }

  pw.Widget _buildUserReportHeader(List<Map<String, dynamic>> users) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [_primaryColor, _secondaryColor],
          begin: pw.Alignment.topLeft,
          end: pw.Alignment.bottomRight,
        ),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Text(
                  'USERS',
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DINAS PEMUDA DAN OLAHRAGA',
                      style: pw.TextStyle(
                        fontSize: 18,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'KABUPATEN BANDUNG',
                      style: pw.TextStyle(
                        fontSize: 16,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'DAFTAR PENGGUNA',
                      style: pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(20)),
            ),
            child: pw.Text(
              'Total: ${users.length} Pengguna',
              style: pw.TextStyle(
                fontSize: 12,
                color: _primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildUserTable(List<Map<String, dynamic>> users) {
    // Batasi jumlah user yang ditampilkan untuk menghindari terlalu banyak halaman
    final limitedUsers =
        users.take(20).toList(); // Maksimal 20 user untuk satu halaman

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Daftar Pengguna',
            style: pw.TextStyle(
              fontSize: 16,
              color: _textColor,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          if (users.length > 20) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFFFF3CD),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                border: pw.Border.all(color: PdfColor.fromInt(0xFFFFEAA7)),
              ),
              child: pw.Text(
                'Menampilkan 20 data teratas dari ${users.length} total pengguna',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColor.fromInt(0xFF856404),
                ),
              ),
            ),
            pw.SizedBox(height: 8),
          ],
          pw.Table(
            border: pw.TableBorder.all(
              color: _borderColor,
              width: 0.5,
            ),
            columnWidths: const {
              0: pw.FixedColumnWidth(35), // No
              1: pw.FixedColumnWidth(110), // Nama
              2: pw.FixedColumnWidth(140), // Email
              3: pw.FixedColumnWidth(70), // Status
              4: pw.FixedColumnWidth(90), // Tanggal Daftar
            },
            children: [
              // Header
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: _primaryColor,
                ),
                children: [
                  _buildTableHeader('No'),
                  _buildTableHeader('Nama'),
                  _buildTableHeader('Email'),
                  _buildTableHeader('Status'),
                  _buildTableHeader('Tanggal Daftar'),
                ],
              ),
              // Data rows
              ...limitedUsers.asMap().entries.map((entry) {
                final index = entry.key;
                final user = entry.value;

                return pw.TableRow(
                  children: [
                    _buildTableCell('${index + 1}'),
                    _buildTableCell(user['name'] ?? 'Tidak diketahui'),
                    _buildTableCell(user['email'] ?? 'Tidak diketahui'),
                    _buildUserStatusCell(user['status'] ?? 'active'),
                    _buildTableCell(_formatDate(user['created_at'])),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildUserStatusCell(String status) {
    final isActive = status == 'active';
    final color = isActive ? _primaryColor : _secondaryColor;
    final text = isActive ? 'Aktif' : 'Nonaktif';

    return pw.Container(
      padding: const pw.EdgeInsets.all(4),
      margin: const pw.EdgeInsets.all(4),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8,
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  // Method untuk generate detailed report
  Future<String> generateDetailedReport({
    required String period,
    required Map<String, dynamic> reportData,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return generateModernReport(
      reportData: reportData,
      period: period,
      startDate: startDate ?? DateTime.now(),
      endDate: endDate ?? DateTime.now(),
    );
  }
}
