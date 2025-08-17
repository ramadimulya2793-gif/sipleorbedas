import 'package:excel/excel.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:html' as html;
import 'excel_export_helpers.dart';

class ExcelExportService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Export laporan harian
  Future<String> exportDailyReport(DateTime date) async {
    try {
      final excel = Excel.createExcel();
      await ExcelExportHelpers.createSummarySheet(excel, date);
      await ExcelExportHelpers.createBookingDetailSheet(excel, date);
      await ExcelExportHelpers.createFieldAnalysisSheet(excel, date);
      final excelBytes = excel.encode()!;
      final blob = html.Blob([excelBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute(
            'download', 'Laporan_Harian_${_dateFormat.format(date)}.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
      print('✅ Excel downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error exporting daily report: $e');
      rethrow;
    }
  }

  // Export laporan mingguan
  Future<String> exportWeeklyReport(DateTime startDate) async {
    try {
      final excel = Excel.createExcel();
      final endDate = startDate.add(const Duration(days: 7));
      await ExcelExportHelpers.createWeeklySummarySheet(
          excel, startDate, endDate);
      await ExcelExportHelpers.createWeeklyBookingSheet(
          excel, startDate, endDate);
      await ExcelExportHelpers.createCustomerAnalysisSheet(
          excel, startDate, endDate);
      final excelBytes = excel.encode()!;
      final blob = html.Blob([excelBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download',
            'Laporan_Mingguan_${_dateFormat.format(startDate)}.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
      print('✅ Excel downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error exporting weekly report: $e');
      rethrow;
    }
  }

  // Export laporan bulanan
  Future<String> exportMonthlyReport(DateTime month) async {
    try {
      final excel = Excel.createExcel();
      final startDate = DateTime(month.year, month.month, 1);
      final endDate = DateTime(month.year, month.month + 1, 0);
      await ExcelExportHelpers.createWeeklySummarySheet(
          excel, startDate, endDate);
      await ExcelExportHelpers.createWeeklyBookingSheet(
          excel, startDate, endDate);
      await ExcelExportHelpers.createCustomerAnalysisSheet(
          excel, startDate, endDate);
      final excelBytes = excel.encode()!;
      final blob = html.Blob([excelBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download',
            'Laporan_Bulanan_${DateFormat('MM_yyyy').format(month)}.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
      print('✅ Excel downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error exporting monthly report: $e');
      rethrow;
    }
  }

  // Export laporan dengan periode yang dapat disesuaikan
  Future<String> exportLaporanExcel({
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
      final excel = Excel.createExcel();
      
      // Buat sheet summary
      await ExcelExportHelpers.createSummarySheet(excel, startDate, endDate);
      
      // Buat sheet detail booking
      await ExcelExportHelpers.createBookingDetailSheet(excel, startDate, endDate);
      
      // Buat sheet analisis lapangan
      await ExcelExportHelpers.createFieldAnalysisSheet(excel, startDate, endDate);
      
      final excelBytes = excel.encode()!;
      final blob = html.Blob([excelBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', fileName)
        ..click();
      html.Url.revokeObjectUrl(url);
      
      print('✅ Excel downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error exporting Excel laporan: $e');
      rethrow;
    }
  }

  // Export data user
  Future<String> exportUsers(List<Map<String, dynamic>> users) async {
    try {
      final excel = Excel.createExcel();
      await ExcelExportHelpers.createUsersSheet(excel, users);
      final excelBytes = excel.encode()!;
      final blob = html.Blob([excelBytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute(
            'download', 'Data_User_${_dateFormat.format(DateTime.now())}.xlsx')
        ..click();
      html.Url.revokeObjectUrl(url);
      print('✅ Excel downloaded for web');
      return 'web_download';
    } catch (e) {
      print('❌ Error exporting users: $e');
      rethrow;
    }
  }

  // Open exported file (for web, just show message)
  Future<void> openExportedFile(String filePath) async {
    try {
      // For web, file is already downloaded, just show success message
      print('✅ File downloaded for web: $filePath');
    } catch (e) {
      print('❌ Error with file download: $e');
      rethrow;
    }
  }
}
