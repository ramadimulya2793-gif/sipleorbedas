import 'package:excel/excel.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class ExcelExportHelpers {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Create summary sheet dengan data yang lebih lengkap
  static Future<void> createSummarySheet(Excel excel, DateTime startDate,
      [DateTime? endDate]) async {
    try {
      final sheet = excel['Ringkasan'];
      final endDateFinal = endDate ?? startDate;

      // Header
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        ..value = TextCellValue(
            'LAPORAN PENDAPATAN - ${_dateFormat.format(startDate)} s/d ${_dateFormat.format(endDateFinal)}')
        ..cellStyle = CellStyle(
          bold: true,
          fontSize: 16,
          horizontalAlign: HorizontalAlign.Center,
        );

      // Get booking data for the date range
      final startDateStr = startDate.toIso8601String().split('T')[0];
      final endDateStr = endDateFinal.toIso8601String().split('T')[0];

      print('🔍 Debug: Querying bookings from $startDateStr to $endDateStr');

      final response = await _supabase
          .from('bookings')
          .select('*')
          .gte('booking_date', startDateStr)
          .lte('booking_date', endDateStr)
          .order('created_at', ascending: false);

      final bookings = response as List;

      print('🔍 Debug: Found ${bookings.length} bookings for date range');
      if (bookings.isNotEmpty) {
        print('🔍 Debug: First booking: ${bookings.first}');
      }

      // Get user count
      final userResponse = await _supabase.from('profiles').select('id');
      final totalUsers = (userResponse as List).length;

      // Calculate statistics
      final totalBookings = bookings.length;
      final confirmedBookings =
          bookings.where((b) => b['status'] == 'confirmed').length;
      final completedBookings =
          bookings.where((b) => b['status'] == 'completed').length;
      final pendingBookings =
          bookings.where((b) => b['status'] == 'pending').length;
      final cancelledBookings =
          bookings.where((b) => b['status'] == 'cancelled').length;

      double totalRevenue = 0.0;
      for (var booking in bookings) {
        if (booking['status'] == 'confirmed' ||
            booking['status'] == 'completed') {
          totalRevenue += (booking['total_price'] ?? 0.0).toDouble();
        }
      }

      // Add summary data
      int row = 2;

      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Total Pendapatan')
        ..cellStyle = CellStyle(bold: true);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = TextCellValue(_currencyFormat.format(totalRevenue))
        ..cellStyle = CellStyle(bold: true, fontSize: 14);

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Total Booking')
        ..cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = IntCellValue(totalBookings);

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Total User Aktif')
        ..cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = IntCellValue(totalUsers);

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Booking Selesai')
        ..cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = IntCellValue(completedBookings);

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Booking Dibatalkan')
        ..cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = IntCellValue(cancelledBookings);

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Booking Dikonfirmasi')
        ..cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = IntCellValue(confirmedBookings);

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Booking Pending')
        ..cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = IntCellValue(pendingBookings);

      // Add target vs achievement
      row += 2;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('TARGET VS PENCAPAIAN')
        ..cellStyle = CellStyle(
          bold: true,
          fontSize: 14,
        );

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Target Pendapatan (Bulanan)')
        ..cellStyle = CellStyle(bold: true);
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
              .value =
          TextCellValue(_currencyFormat.format(50000000)); // Default target

      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        ..value = TextCellValue('Pencapaian')
        ..cellStyle = CellStyle(bold: true);
      final achievement = (totalRevenue / 50000000 * 100);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = TextCellValue('${achievement.toStringAsFixed(1)}%')
        ..cellStyle = CellStyle(bold: true, fontSize: 14);
    } catch (e) {
      print('❌ Error creating summary sheet: $e');
    }
  }

  // Create booking detail sheet dengan data yang lebih lengkap
  static Future<void> createBookingDetailSheet(Excel excel, DateTime startDate,
      [DateTime? endDate]) async {
    try {
      final sheet = excel['Detail Booking'];
      final endDateFinal = endDate ?? startDate;

      // Header
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        ..value = TextCellValue(
            'DETAIL BOOKING - ${_dateFormat.format(startDate)} s/d ${_dateFormat.format(endDateFinal)}')
        ..cellStyle = CellStyle(
          bold: true,
          fontSize: 16,
          horizontalAlign: HorizontalAlign.Center,
        );

      // Column headers
      final headers = [
        'No',
        'ID Booking',
        'Nama Pemesan',
        'Lapangan',
        'Tanggal',
        'Jam',
        'Status',
        'Total Harga',
        'Metode Pembayaran'
      ];
      for (int i = 0; i < headers.length; i++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 2))
          ..value = TextCellValue(headers[i])
          ..cellStyle =
              CellStyle(bold: true, horizontalAlign: HorizontalAlign.Center);
      }

      // Get booking data
      final startDateStr = startDate.toIso8601String().split('T')[0];
      final endDateStr = endDateFinal.toIso8601String().split('T')[0];

      print(
          '🔍 Debug: Querying booking details from $startDateStr to $endDateStr');

      final response = await _supabase
          .from('bookings')
          .select('*')
          .gte('booking_date', startDateStr)
          .lte('booking_date', endDateStr)
          .order('created_at', ascending: false);

      final bookings = response as List;

      print('🔍 Debug: Found ${bookings.length} bookings for detail sheet');
      if (bookings.isNotEmpty) {
        print('🔍 Debug: First booking detail: ${bookings.first}');
      }

      // Add booking data
      for (int i = 0; i < bookings.length; i++) {
        final booking = bookings[i];
        final row = i + 3;

        // Get field info
        String fieldName = 'Lapangan Tidak Diketahui';
        try {
          final fieldResponse = await _supabase
              .from('fields')
              .select('name')
              .eq('id', booking['field_id'])
              .single();
          fieldName = fieldResponse['name'] ?? 'Lapangan Tidak Diketahui';
        } catch (e) {
          print('❌ Error getting field info: $e');
        }

        // Get user info
        String userName = 'User Tidak Diketahui';
        try {
          final userResponse = await _supabase
              .from('profiles')
              .select('name')
              .eq('id', booking['user_id'])
              .single();
          userName = userResponse['name'] ?? 'User Tidak Diketahui';
        } catch (e) {
          print('❌ Error getting user info: $e');
        }

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          ..value = IntCellValue(i + 1)
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
            .value = TextCellValue(booking['id']);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
            .value = TextCellValue(userName);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
            .value = TextCellValue(fieldName);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
            .value = TextCellValue(_formatDate(booking['booking_date']));

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
            .value = TextCellValue(booking['time_slot'] ?? 'Tidak diketahui');

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row))
            .value = TextCellValue(_getStatusText(booking['status']));

        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row))
                .value =
            TextCellValue(_currencyFormat
                .format((booking['total_price'] ?? 0.0).toDouble()));

        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row))
                .value =
            TextCellValue(booking['payment_method'] ?? 'Tidak diketahui');
      }

      // Note: Column width adjustment not available in this excel package
    } catch (e) {
      print('❌ Error creating booking detail sheet: $e');
    }
  }

  // Create field analysis sheet dengan data yang lebih lengkap
  static Future<void> createFieldAnalysisSheet(Excel excel, DateTime startDate,
      [DateTime? endDate]) async {
    try {
      final sheet = excel['Analisis Lapangan'];
      final endDateFinal = endDate ?? startDate;

      // Header
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        ..value = TextCellValue(
            'ANALISIS LAPANGAN - ${_dateFormat.format(startDate)} s/d ${_dateFormat.format(endDateFinal)}')
        ..cellStyle = CellStyle(
          bold: true,
          fontSize: 16,
          horizontalAlign: HorizontalAlign.Center,
        );

      // Column headers
      final headers = [
        'Lapangan',
        'Total Booking',
        'Booking Selesai',
        'Booking Pending',
        'Booking Dibatalkan',
        'Total Pendapatan',
        'Rata-rata per Booking'
      ];
      for (int i = 0; i < headers.length; i++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 2))
          ..value = TextCellValue(headers[i])
          ..cellStyle =
              CellStyle(bold: true, horizontalAlign: HorizontalAlign.Center);
      }

      // Get booking data
      final response = await _supabase
          .from('bookings')
          .select('*')
          .gte('booking_date', startDate.toIso8601String().split('T')[0])
          .lte('booking_date', endDateFinal.toIso8601String().split('T')[0]);

      final bookings = response as List;

      // Group by field
      final fieldStats = <String, Map<String, dynamic>>{};

      for (var booking in bookings) {
        // Get field name
        String fieldName = 'Tidak diketahui';
        try {
          final fieldResponse = await _supabase
              .from('fields')
              .select('name')
              .eq('id', booking['field_id'])
              .single();
          fieldName = fieldResponse['name'] ?? 'Tidak diketahui';
        } catch (e) {
          print('❌ Error getting field info: $e');
        }

        final price = (booking['total_price'] ?? 0.0).toDouble();
        final status = booking['status'] ?? 'pending';

        if (!fieldStats.containsKey(fieldName)) {
          fieldStats[fieldName] = {
            'totalBookings': 0,
            'completedBookings': 0,
            'pendingBookings': 0,
            'cancelledBookings': 0,
            'revenue': 0.0,
          };
        }

        fieldStats[fieldName]!['totalBookings']++;
        fieldStats[fieldName]!['revenue'] += price;

        switch (status) {
          case 'completed':
            fieldStats[fieldName]!['completedBookings']++;
            break;
          case 'pending':
            fieldStats[fieldName]!['pendingBookings']++;
            break;
          case 'cancelled':
            fieldStats[fieldName]!['cancelledBookings']++;
            break;
        }
      }

      // Add field statistics
      int row = 3;
      for (var entry in fieldStats.entries) {
        final fieldName = entry.key;
        final stats = entry.value;
        final avgRevenue = stats['totalBookings'] > 0
            ? stats['revenue'] / stats['totalBookings']
            : 0.0;

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
            .value = TextCellValue(fieldName);

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          ..value = IntCellValue(stats['totalBookings'])
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          ..value = IntCellValue(stats['completedBookings'])
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
          ..value = IntCellValue(stats['pendingBookings'])
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          ..value = IntCellValue(stats['cancelledBookings'])
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
            .value = TextCellValue(_currencyFormat.format(stats['revenue']));

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row))
            .value = TextCellValue(_currencyFormat.format(avgRevenue));

        row++;
      }

      // Note: Column width adjustment not available in this excel package
    } catch (e) {
      print('❌ Error creating field analysis sheet: $e');
    }
  }

  // Create weekly summary sheet
  static Future<void> createWeeklySummarySheet(
      Excel excel, DateTime startDate, DateTime endDate) async {
    await createSummarySheet(excel, startDate, endDate);
  }

  // Create weekly booking sheet
  static Future<void> createWeeklyBookingSheet(
      Excel excel, DateTime startDate, DateTime endDate) async {
    await createBookingDetailSheet(excel, startDate, endDate);
  }

  // Create customer analysis sheet
  static Future<void> createCustomerAnalysisSheet(
      Excel excel, DateTime startDate, DateTime endDate) async {
    try {
      final sheet = excel['Analisis Customer'];

      // Header
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        ..value = TextCellValue(
            'ANALISIS CUSTOMER - ${_dateFormat.format(startDate)} s/d ${_dateFormat.format(endDate)}')
        ..cellStyle = CellStyle(
          bold: true,
          fontSize: 16,
          horizontalAlign: HorizontalAlign.Center,
        );

      // Column headers
      final headers = [
        'Nama Customer',
        'Email',
        'Total Booking',
        'Total Pendapatan',
        'Rata-rata per Booking',
        'Status Terakhir'
      ];
      for (int i = 0; i < headers.length; i++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 2))
          ..value = TextCellValue(headers[i])
          ..cellStyle =
              CellStyle(bold: true, horizontalAlign: HorizontalAlign.Center);
      }

      // Get booking data
      final response = await _supabase
          .from('bookings')
          .select('*')
          .gte('booking_date', startDate.toIso8601String().split('T')[0])
          .lte('booking_date', endDate.toIso8601String().split('T')[0]);

      final bookings = response as List;

      // Group by customer
      final customerStats = <String, Map<String, dynamic>>{};

      for (var booking in bookings) {
        // Get user info
        String customerName = 'Tidak diketahui';
        String customerEmail = 'Tidak diketahui';
        try {
          final userResponse = await _supabase
              .from('profiles')
              .select('name, email')
              .eq('id', booking['user_id'])
              .single();
          customerName = userResponse['name'] ?? 'Tidak diketahui';
          customerEmail = userResponse['email'] ?? 'Tidak diketahui';
        } catch (e) {
          print('❌ Error getting user info: $e');
        }

        final price = (booking['total_price'] ?? 0.0).toDouble();
        final status = booking['status'] ?? 'pending';

        if (!customerStats.containsKey(customerName)) {
          customerStats[customerName] = {
            'email': customerEmail,
            'totalBookings': 0,
            'revenue': 0.0,
            'lastStatus': status,
          };
        }

        customerStats[customerName]!['totalBookings']++;
        customerStats[customerName]!['revenue'] += price;
        customerStats[customerName]!['lastStatus'] = status;
      }

      // Add customer statistics
      int row = 3;
      for (var entry in customerStats.entries) {
        final customerName = entry.key;
        final stats = entry.value;
        final avgRevenue = stats['totalBookings'] > 0
            ? stats['revenue'] / stats['totalBookings']
            : 0.0;

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
            .value = TextCellValue(customerName);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
            .value = TextCellValue(stats['email']);

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          ..value = IntCellValue(stats['totalBookings'])
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
            .value = TextCellValue(_currencyFormat.format(stats['revenue']));

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
            .value = TextCellValue(_currencyFormat.format(avgRevenue));

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
            .value = TextCellValue(_getStatusText(stats['lastStatus']));

        row++;
      }

      // Note: Column width adjustment not available in this excel package
    } catch (e) {
      print('❌ Error creating customer analysis sheet: $e');
    }
  }

  // Create users sheet
  static Future<void> createUsersSheet(
      Excel excel, List<Map<String, dynamic>> users) async {
    try {
      final sheet = excel['Daftar User'];

      // Header
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        ..value = TextCellValue('DAFTAR PENGGUNA SISTEM')
        ..cellStyle = CellStyle(
          bold: true,
          fontSize: 16,
          horizontalAlign: HorizontalAlign.Center,
        );

      // Column headers
      final headers = [
        'No',
        'Nama',
        'Email',
        'Status',
        'Tanggal Daftar',
        'Total Booking'
      ];
      for (int i = 0; i < headers.length; i++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 2))
          ..value = TextCellValue(headers[i])
          ..cellStyle =
              CellStyle(bold: true, horizontalAlign: HorizontalAlign.Center);
      }

      // Add user data
      for (int i = 0; i < users.length; i++) {
        final user = users[i];
        final row = i + 3;

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          ..value = IntCellValue(i + 1)
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
            .value = user['name'] ?? 'Tidak diketahui';

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
            .value = user['email'] ?? 'Tidak diketahui';

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
            .value = user['status'] ?? 'active';

        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
            .value = user['created_at'];

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
          ..value = user['total_bookings'] ?? 0
          ..cellStyle = CellStyle(horizontalAlign: HorizontalAlign.Center);
      }

      // Note: Column width adjustment not available in this excel package
    } catch (e) {
      print('❌ Error creating users sheet: $e');
    }
  }

  // Helper methods
  static String _formatDate(String? dateString) {
    if (dateString == null) return 'Tidak diketahui';
    try {
      final date = DateTime.parse(dateString);
      return _dateFormat.format(date);
    } catch (e) {
      return 'Tidak diketahui';
    }
  }

  static String _getStatusText(String? status) {
    switch (status?.toLowerCase()) {
      case 'completed':
        return 'Selesai';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'pending':
        return 'Menunggu Konfirmasi';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return 'Tidak Diketahui';
    }
  }

  static String _getUserStatusText(String? status) {
    switch (status?.toLowerCase()) {
      case 'active':
        return 'Aktif';
      case 'inactive':
        return 'Nonaktif';
      default:
        return 'Aktif';
    }
  }
}
