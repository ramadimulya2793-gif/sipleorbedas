import 'package:pdf/widgets.dart' as pw;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:html' as html;

class PdfExportService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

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
      final blob = html.Blob([pdfBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download',
            'Laporan_Detail_${period.replaceAll(' ', '_')}_${_dateFormat.format(DateTime.now())}.pdf')
        ..click();
      html.Url.revokeObjectUrl(url);

      print('✅ PDF downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error generating PDF report: $e');
      rethrow;
    }
  }

  // Export users to PDF
  Future<String> exportUsers(List<Map<String, dynamic>> users) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(
                  level: 0,
                  child: pw.Text('Data User'),
                ),
                pw.SizedBox(height: 20),
                // Add user data
                ...users.map(
                    (user) => pw.Text('${user['name']} - ${user['email']}')),
              ],
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final blob = html.Blob([pdfBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute(
            'download', 'Data_User_${_dateFormat.format(DateTime.now())}.pdf')
        ..click();
      html.Url.revokeObjectUrl(url);

      print('✅ PDF downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error exporting users to PDF: $e');
      rethrow;
    }
  }
}
