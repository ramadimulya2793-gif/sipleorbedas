import 'package:supabase_flutter/supabase_flutter.dart';

class BookingService {
  final _supabase = Supabase.instance.client;
  static const String _tableName = 'bookings';

  // Booking status constants
  static const String statusPending = 'pending';
  static const String statusConfirmed = 'confirmed';
  static const String statusCompleted = 'completed';
  static const String statusCancelled = 'cancelled';

  // Get all bookings
  Future<List<Map<String, dynamic>>> getAllBookings() async {
    try {
      final response = await _supabase.from(_tableName).select(
          '*, users:user_id(id, name, email), fields:field_id(id, name)');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error getting all bookings: $e');
      return [];
    }
  }

  // Get bookings by status
  Future<List<Map<String, dynamic>>> getBookingsByStatus(String status) async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select(
              '*, users:user_id(id, name, email), fields:field_id(id, name)')
          .eq('status', status);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error getting bookings by status: $e');
      return [];
    }
  }

  // Get active bookings (confirmed)
  Future<List<Map<String, dynamic>>> getActiveBookings() async {
    return getBookingsByStatus(statusConfirmed);
  }

  // Get completed bookings
  Future<List<Map<String, dynamic>>> getCompletedBookings() async {
    return getBookingsByStatus(statusCompleted);
  }

  // Get pending bookings
  Future<List<Map<String, dynamic>>> getPendingBookings() async {
    return getBookingsByStatus(statusPending);
  }

  // Add new booking
  Future<Map<String, dynamic>> addBooking({
    required String fieldName,
    required String userName,
    required String userEmail,
    required String date,
    required String time,
    required double price,
    String status = statusPending,
  }) async {
    try {
      // Check for existing booking for the same field, date, and time
      final existingBookings = await _supabase
          .from(_tableName)
          .select('id')
          .eq('field_name', fieldName)
          .eq('date', date)
          .eq('time', time)
          .limit(1);

      if (existingBookings.isNotEmpty) {
        return {
          'success': false,
          'message': 'Slot sudah dipesan. Silakan pilih waktu lain.',
        };
      }

      final newBooking = {
        'field_name':
            fieldName.isNotEmpty ? fieldName : 'Lapangan Tidak Diketahui',
        'user_name': userName.isNotEmpty ? userName : 'User Tidak Diketahui',
        'user_email': userEmail.isNotEmpty ? userEmail : 'email@example.com',
        'date': date.isNotEmpty ? date : 'Tanggal Tidak Diketahui',
        'time': time.isNotEmpty ? time : 'Waktu Tidak Diketahui',
        'price': price > 0 ? price : 0.0,
        'status': status.isNotEmpty ? status : 'pending',
        'created_at': DateTime.now().toIso8601String(),
      };

      final response =
          await _supabase.from(_tableName).insert(newBooking).select();

      return {
        'success': true,
        'message': 'Booking berhasil ditambahkan',
        'booking': response[0], // Return the inserted booking data
      };
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        // Unique violation error code
        return {
          'success': false,
          'message': 'Slot sudah dipesan. Silakan pilih waktu lain.',
        };
      }
      print('Error adding booking: $e');
      return {
        'success': false,
        'message': 'Gagal menambahkan booking: ${e.message}',
      };
    } catch (e) {
      print('Error adding booking: $e');
      return {
        'success': false,
        'message': 'Gagal menambahkan booking: $e',
      };
    }
  }

  // Update booking status
  Future<Map<String, dynamic>> updateBookingStatus(
      String bookingId, String newStatus) async {
    try {
      final response = await _supabase
          .from(_tableName)
          .update({'status': newStatus})
          .eq('id', bookingId)
          .select();

      if (response.isEmpty) {
        return {
          'success': false,
          'message': 'Booking tidak ditemukan',
        };
      }

      return {
        'success': true,
        'message': 'Status booking berhasil diupdate',
      };
    } catch (e) {
      print('Error updating booking status: $e');
      return {
        'success': false,
        'message': 'Gagal update status booking: $e',
      };
    }
  }

  // Delete booking
  Future<Map<String, dynamic>> deleteBooking(String bookingId) async {
    try {
      final response = await _supabase
          .from(_tableName)
          .delete()
          .eq('id', bookingId)
          .select();

      if (response.isEmpty) {
        return {
          'success': false,
          'message': 'Booking tidak ditemukan',
        };
      }

      return {
        'success': true,
        'message': 'Booking berhasil dihapus',
      };
    } catch (e) {
      print('Error deleting booking: $e');
      return {
        'success': false,
        'message': 'Gagal menghapus booking: $e',
      };
    }
  }

  // Get total revenue from all bookings (including pending)
  Future<double> getTotalRevenue() async {
    try {
      final response = await _supabase.from(_tableName).select('price');

      double totalRevenue = 0.0;
      for (final booking in response) {
        totalRevenue += (booking['price'] as num).toDouble();
      }
      return totalRevenue;
    } catch (e) {
      print('Error getting total revenue: $e');
      return 0.0;
    }
  }

  // Reset total revenue (not directly applicable with Supabase, data is persistent)
  // This method might need to be re-evaluated or removed depending on your needs.
  Future<void> resetTotalRevenue() async {
    print(
        'Resetting total revenue is not directly applicable with Supabase persistence.');
  }

  // Get booking statistics
  Future<Map<String, dynamic>> getBookingStatistics() async {
    final allBookings = await getAllBookings();
    final activeBookings = await getActiveBookings();
    final completedBookings = await getCompletedBookings();
    final pendingBookings = await getPendingBookings();
    final totalRevenue = await getTotalRevenue();

    return {
      'totalBookings': allBookings.length,
      'activeBookings': activeBookings.length,
      'completedBookings': completedBookings.length,
      'pendingBookings': pendingBookings.length,
      'totalRevenue': totalRevenue,
    };
  }

  // Get recent bookings (last 5)
  Future<List<Map<String, dynamic>>> getRecentBookings({int limit = 5}) async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select('*')
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error getting recent bookings: $e');
      return [];
    }
  }

  // Format currency
  String formatCurrency(double amount) {
    return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        )}';
  }

  // Clear all data (for testing) - This will delete all bookings from Supabase!
  Future<void> clearAllData() async {
    try {
      await _supabase
          .from(_tableName)
          .delete()
          .neq('id', '0'); // Delete all rows
      print('All booking data cleared from Supabase.');
    } catch (e) {
      print('Error clearing all data: $e');
    }
  }

  // Reset revenue only (not directly applicable with Supabase, data is persistent)
  Future<void> resetRevenue() async {
    print(
        'Resetting revenue is not directly applicable with Supabase persistence.');
  }
}
