import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'platform_path_helper.dart';

class PdfExportService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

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
        fileName: fileName,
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
    required String fileName,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader(period, startDate, endDate),
        build: (context) => [
          _buildSummarySection(reportData),
          pw.SizedBox(height: 20),
          _buildBookingDetailsSection(reportData),
        ],
      ),
    );

    try {
      final pdfBytes = await pdf.save();
      final directory = await PlatformPathHelper.getSaveDirectory();
      if (directory == null || directory.isEmpty) {
        throw Exception('Tidak dapat menemukan direktori penyimpanan.');
      }
      final filePath = '$directory/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(pdfBytes);

      print('✅ PDF file saved: $filePath');
      return filePath;
    } catch (e) {
      print('❌ Error saving PDF with PlatformPathHelper: $e');
      rethrow;
    }
  }

  pw.Widget _buildHeader(String period, DateTime start, DateTime end) {
    return pw.Container(
        alignment: pw.Alignment.center,
        child: pw.Column(children: [
          pw.Text('Laporan Pendapatan',
              style:
                  pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 5),
          pw.Text('Periode: $period (${_dateFormat.format(start)} - ${_dateFormat.format(end)})'),
          pw.SizedBox(height: 20),
        ]));
  }

  pw.Widget _buildSummarySection(Map<String, dynamic> reportData) {
    return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Ringkasan',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          pw.SizedBox(height: 10),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Total Pendapatan:'),
            pw.Text(_formatCurrency(reportData['totalRevenue']),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ]),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Total Booking:'),
            pw.Text(reportData['totalBookings'].toString(),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ]),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Booking Selesai:'),
            pw.Text(reportData['completedBookings'].toString(),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ]),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Booking Dibatalkan:'),
            pw.Text(reportData['cancelledBookings'].toString(),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ]),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Total Pengguna:'),
            pw.Text(reportData['totalUsers'].toString(),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ]),
        ]);
  }

  pw.Widget _buildBookingDetailsSection(Map<String, dynamic> reportData) {
    final List<Map<String, dynamic>> bookings =
        List<Map<String, dynamic>>.from(reportData['bookingsList'] ?? []);

    return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(height: 20),
          pw.Text('Detail Booking',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          pw.Table.fromTextArray(
            headers: ['Tanggal', 'Pemesan', 'Lapangan', 'Status', 'Harga'],
            data: bookings
                .map((booking) => [
                      _dateFormat
                          .format(DateTime.parse(booking['booking_date'])),
                      booking['userName'] ?? 'N/A',
                      booking['fieldName'] ?? 'N/A',
                      booking['status'] ?? 'N/A',
                      _formatCurrency(booking['total_price'])
                    ])
                .toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellAlignment: pw.Alignment.center,
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey300,
            ),
          ),
        ]);
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return 'Rp 0';
    final number =
        amount is num ? amount : double.tryParse(amount.toString()) ?? 0;
    return _currencyFormat.format(number);
  }

  // Generate detailed report
  Future<String> generateDetailedReport({
    required String period,
    required Map<String, dynamic> reportData,
    required DateTime? startDate,
    required DateTime? endDate,
  }) async {
    try {
      final pdf = pw.Document();

      // Get booking data
      final response = await _supabase
          .from('bookings')
          .select('*')
          .eq('booking_date', DateTime.now().toIso8601String().split('T')[0]);

      final bookings = response as List;

      // Get fields data separately
      final fieldsResponse =
          await _supabase.from('fields').select('id, name, type, price');

      final fields = fieldsResponse as List;
      Map<String, Map<String, dynamic>> fieldsMap = {};

      for (var field in fields) {
        fieldsMap[field['id']] = {
          'name': field['name'],
          'type': field['type'],
          'price': field['price'],
        };
      }

      // Combine booking data with field data
      List<Map<String, dynamic>> bookingsWithFields = [];
      for (var booking in bookings) {
        String fieldId = booking['field_id'] ?? '';
        Map<String, dynamic> fieldInfo = fieldsMap[fieldId] ??
            {
              'name': 'Lapangan Tidak Diketahui',
              'type': 'Unknown',
              'price': 0.0,
            };

        bookingsWithFields.add({
          ...booking,
          'field_name': fieldInfo['name'],
          'field_type': fieldInfo['type'],
          'field_price': fieldInfo['price'],
        });
      }

      // Create PDF content
      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(
                  level: 0,
                  child: pw.Text('Laporan Detail - $period'),
                ),
                pw.SizedBox(height: 20),
                pw.Text('Total Booking: ${bookingsWithFields.length}'),
                pw.Text('Periode: $period'),
                pw.Text(
                    'Tanggal Generate: ${_dateFormat.format(DateTime.now())}'),
                pw.SizedBox(height: 20),
                // Add more content as needed
              ],
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final directory = await PlatformPathHelper.getSaveDirectory();
      final fileName =
          'Laporan_Detail_${period.replaceAll(' ', '_')}_${_dateFormat.format(DateTime.now())}.pdf';
      final filePath = '$directory/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(pdfBytes);

      print('✅ PDF file saved: $filePath');
      return filePath;
    } catch (e) {
      print('❌ Error generating PDF report: $e');
      rethrow;
    }
  }

  // Export users to PDF
  Future<String> exportUsers(List<Map<String, dynamic>> users) async {
    try {
      final pdf = pw.Document();
      final now = DateTime.now();
      final formattedDate =
          DateFormat('d MMMM yyyy, HH:mm', 'id_ID').format(now);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context context) {
            return pw.Container(
              alignment: pw.Alignment.center,
              margin: const pw.EdgeInsets.only(bottom: 20),
              child: pw.Column(
                children: [
                  pw.Text('Laporan Data Pengguna',
                      style: pw.TextStyle(
                          fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Diekspor pada: $formattedDate',
                      style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
            );
          },
          build: (pw.Context context) {
            return [
              pw.Table.fromTextArray(
                headers: [
                  'No',
                  'Nama',
                  'Email',
                  'No. Telepon',
                  'Role',
                  'Status',
                  'Tanggal Dibuat'
                ],
                data: List<List<String>>.generate(
                  users.length,
                  (index) {
                    final user = users[index];
                    final createdAtRaw = user['created_at'];
                    final createdAt = createdAtRaw != null
                        ? DateFormat('dd/MM/yyyy')
                            .format(DateTime.parse(createdAtRaw))
                        : 'N/A';

                    // Safely access is_active and convert to bool
                    dynamic isActiveRaw = user['is_active'];
                    bool isActive = false;
                    if (isActiveRaw is bool) {
                      isActive = isActiveRaw;
                    } else if (isActiveRaw is String) {
                      isActive = isActiveRaw.toLowerCase() == 'true';
                    }

                    return [
                      (index + 1).toString(),
                      user['name'] ?? 'N/A',
                      user['email'] ?? 'N/A',
                      user['phone'] ?? 'N/A',
                      user['role'] ?? 'user',
                      isActive ? 'Aktif' : 'Nonaktif',
                      createdAt,
                    ];
                  },
                ),
                border: pw.TableBorder.all(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey300,
                ),
                cellHeight: 30,
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.centerLeft,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.center,
                  4: pw.Alignment.center,
                  5: pw.Alignment.center,
                  6: pw.Alignment.center,
                },
                cellPadding: const pw.EdgeInsets.all(5),
              ),
              pw.SizedBox(height: 20),
              pw.Text('Total Pengguna: ${users.length}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ];
          },
          footer: (pw.Context context) {
            return pw.Container(
              alignment: pw.Alignment.centerRight,
              margin: const pw.EdgeInsets.only(top: 10),
              child: pw.Text(
                  'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                  style:
                      const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final directory = await PlatformPathHelper.getSaveDirectory();
      if (directory == null || directory.isEmpty) {
        throw Exception('Tidak dapat menemukan direktori penyimpanan.');
      }
      final fileName =
          'Data_Pengguna_${DateFormat('yyyyMMdd_HHmmss').format(now)}.pdf';
      final filePath = '$directory/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(pdfBytes);

      print('✅ PDF file saved: $filePath');
      return filePath;
    } catch (e) {
      print('❌ Error exporting users to PDF: $e');
      rethrow;
    }
  }
}
