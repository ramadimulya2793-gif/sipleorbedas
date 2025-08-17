import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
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
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'Laporan_Harian_${_dateFormat.format(date)}.xlsx';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(excelBytes);
      print('✅ Excel file saved: $filePath');
      return filePath;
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
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'Laporan_Mingguan_${_dateFormat.format(startDate)}.xlsx';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(excelBytes);
      print('✅ Excel file saved: $filePath');
      return filePath;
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
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'Laporan_Bulanan_${DateFormat('MM_yyyy').format(month)}.xlsx';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(excelBytes);
      print('✅ Excel file saved: $filePath');
      return filePath;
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
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(excelBytes);
      
      print('✅ Excel file saved: $filePath');
      return filePath;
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
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'Data_User_${_dateFormat.format(DateTime.now())}.xlsx';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(excelBytes);
      print('✅ Excel file saved: $filePath');
      return filePath;
    } catch (e) {
      print('❌ Error exporting users: $e');
      rethrow;
    }
  }

  // Open exported file
  Future<void> openExportedFile(String filePath) async {
    try {
      await OpenFile.open(filePath);
      print('✅ File opened: $filePath');
    } catch (e) {
      print('❌ Error opening file: $e');
      rethrow;
    }
  }
}
