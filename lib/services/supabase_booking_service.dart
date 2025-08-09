import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseBookingService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get available time slots for a specific field and date
  Future<List<String>> getAvailableTimeSlots(
      String fieldId, DateTime date) async {
    try {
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

      // Get booked time slots for this field and date
      final response = await _supabase
          .from('bookings')
          .select('time_slot')
          .eq('field_id', fieldId)
          .eq('booking_date', date.toIso8601String().split('T')[0])
          .eq('status', 'confirmed');

      final bookedSlots = (response as List)
          .map((booking) => booking['time_slot'] as String)
          .toList();

      // Return available slots (all slots minus booked slots)
      return allTimeSlots.where((slot) => !bookedSlots.contains(slot)).toList();
    } catch (e) {
      print('❌ Error getting available time slots: $e');
      return [];
    }
  }

  // Create a new booking
  Future<Map<String, dynamic>?> createBooking({
    required String fieldId,
    required String userId,
    required DateTime bookingDate,
    required String timeSlot,
    required double totalPrice,
    String? paymentMethod, // Tambahkan parameter payment method
  }) async {
    try {
      print('🔍 Creating booking with payment method: $paymentMethod');

      // Ensure field_id is a valid UUID format
      if (!fieldId.contains('-')) {
        print('⚠️ Field ID is not UUID format, converting...');
        fieldId = '00000000-0000-0000-0000-${fieldId.padLeft(12, '0')}';
      }

      // Cek apakah booking sudah ada untuk user, field, date, dan time yang sama
      print('🔍 Checking for existing booking...');
      final existingBooking = await _supabase
          .from('bookings')
          .select('*')
          .eq('user_id', userId)
          .eq('field_id', fieldId)
          .eq('booking_date', bookingDate.toIso8601String().split('T')[0])
          .eq('time_slot', timeSlot)
          .maybeSingle();

      if (existingBooking != null) {
        print('⚠️ Booking already exists for this user, field, date, and time');
        print('📊 Existing booking: $existingBooking');

        // Jika booking sudah ada dan status pending, return booking yang ada
        if (existingBooking['status'] == 'pending') {
          print('✅ Returning existing pending booking');
          return existingBooking;
        }

        // Jika booking sudah ada dengan status lain, throw error
        throw Exception(
            'Booking sudah ada untuk lapangan, tanggal, dan waktu yang sama');
      }

      final bookingData = {
        'field_id': fieldId,
        'user_id': userId,
        'booking_date': bookingDate.toIso8601String().split('T')[0],
        'time_slot': timeSlot,
        'payment_method': paymentMethod ??
            'Tidak Diketahui', // Gunakan payment method yang sebenarnya
        'total_price': totalPrice,
        'status': 'pending', // Status pending untuk admin kelola
        'created_at': DateTime.now().toIso8601String(),
      };

      print('📊 Booking data to insert: $bookingData');
      print('🔍 Status being set: pending');
      print('🔍 Payment method being set: confirmed');

      // Test connection first
      try {
        final testResponse =
            await _supabase.from('bookings').select('count').limit(1);
        print('✅ Can read from bookings table: $testResponse');
      } catch (e) {
        print('❌ Cannot read from bookings table: $e');
        return null;
      }

      // Try to insert the booking
      print('🔄 Attempting to insert booking...');
      final response =
          await _supabase.from('bookings').insert(bookingData).select();
      print('✅ Booking created successfully');
      print('📊 Response: $response');

      // Verify the booking status
      if (response.isNotEmpty) {
        final createdBooking = response[0];
        print('🔍 Created booking status: ${createdBooking['status']}');
        print(
            '🔍 Created booking payment_method: ${createdBooking['payment_method']}');
        print('🔍 Created booking ID: ${createdBooking['id']}');
        print('🔍 Created booking field_id: ${createdBooking['field_id']}');
        print('🔍 Created booking user_id: ${createdBooking['user_id']}');
      }

      // Return the created booking data
      if (response.isNotEmpty) {
        return response[0];
      }
      return null;
    } catch (e) {
      print('❌ Error creating booking: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: ${e.toString()}');

      // Check if it's a PostgrestException
      if (e.toString().contains('PostgrestException')) {
        print(
            '🔍 This is a PostgrestException - likely database/permission issue');
        print('🔍 Full error: $e');
      }

      // Check if it's an AuthException
      if (e.toString().contains('AuthException')) {
        print('🔍 This is an AuthException - authentication issue');
      }

      // Check if it's a network error
      if (e.toString().contains('SocketException') ||
          e.toString().contains('TimeoutException')) {
        print('🔍 This is a network error - connection issue');
      }

      return null;
    }
  }

  // Get user's bookings
  Future<List<Map<String, dynamic>>> getUserBookings(String userId) async {
    try {
      print('🔍 Getting bookings for user: $userId');

      // Query bookings tanpa join dulu
      final response = await _supabase
          .from('bookings')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      print('📊 Found ${(response as List).length} bookings for user');

      // Debug: print setiap booking
      for (int i = 0; i < (response as List).length; i++) {
        final booking = (response as List)[i];
        print('📊 Booking $i:');
        print('  - Field ID: ${booking['field_id']}');
        print('  - Status: ${booking['status']}');
        print('  - Date: ${booking['booking_date']}');
        print('  - Time: ${booking['time_slot']}');
      }

      // Fetch field data separately untuk setiap booking
      final bookingsWithFields = <Map<String, dynamic>>[];

      for (final booking in response) {
        try {
          // Get field data
          final fieldResponse = await _supabase
              .from('fields')
              .select('name, type, price')
              .eq('id', booking['field_id'])
              .maybeSingle();

          String fieldName = 'Lapangan Tidak Diketahui';
          String fieldType = 'Unknown';
          double fieldPrice = 0.0;

          if (fieldResponse != null) {
            fieldName = fieldResponse['name'] ?? 'Lapangan Tidak Diketahui';
            fieldType = fieldResponse['type'] ?? 'Unknown';
            fieldPrice = (fieldResponse['price'] ?? 0.0).toDouble();

            print('✅ Field data for booking ${booking['id']}:');
            print('  - Field Name: $fieldName');
            print('  - Field Type: $fieldType');
            print('  - Field Price: $fieldPrice');
          } else {
            print(
                '❌ No field data found for booking ${booking['id']} with field_id: ${booking['field_id']}');
          }

          bookingsWithFields.add({
            ...Map<String, dynamic>.from(booking),
            'field_name': fieldName,
            'field_type': fieldType,
            'field_price': fieldPrice,
          });
        } catch (e) {
          print('❌ Error fetching field data for booking ${booking['id']}: $e');
          // Add booking without field data
          bookingsWithFields.add({
            ...Map<String, dynamic>.from(booking),
            'field_name': 'Lapangan Tidak Diketahui',
            'field_type': 'Unknown',
            'field_price': 0.0,
          });
        }
      }

      print('✅ Successfully processed ${bookingsWithFields.length} bookings');
      return bookingsWithFields;
    } catch (e) {
      print('❌ Error getting user bookings: $e');
      return [];
    }
  }

  // Get bookings by date range
  Future<List<Map<String, dynamic>>> getBookingsByDateRange(
      DateTime startDate, DateTime endDate) async {
    try {
      print('🔍 Getting bookings from $startDate to $endDate...');

      final startDateStr = startDate.toIso8601String().split('T')[0];
      final endDateStr = endDate.toIso8601String().split('T')[0];

      final response = await _supabase
          .from('bookings')
          .select('*')
          .gte('booking_date', startDateStr)
          .lte('booking_date', endDateStr)
          .order('created_at', ascending: false);

      print('📊 Found ${(response as List).length} bookings for date range');

      final bookings =
          await Future.wait((response as List).map((booking) async {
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

        return {
          ...booking,
          'field_name': fieldName,
          'user_name': userName,
        };
      }));

      return bookings.cast<Map<String, dynamic>>();
    } catch (e) {
      print('❌ Error getting bookings by date range: $e');
      return [];
    }
  }

  // Get booking statistics by date range
  Future<Map<String, dynamic>> getBookingStatisticsByDateRange(
      DateTime startDate, DateTime endDate) async {
    try {
      final bookings = await getBookingsByDateRange(startDate, endDate);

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

      return {
        'totalBookings': totalBookings,
        'confirmedBookings': confirmedBookings,
        'completedBookings': completedBookings,
        'pendingBookings': pendingBookings,
        'cancelledBookings': cancelledBookings,
        'totalRevenue': totalRevenue,
      };
    } catch (e) {
      print('❌ Error getting booking statistics by date range: $e');
      return {
        'totalBookings': 0,
        'confirmedBookings': 0,
        'completedBookings': 0,
        'pendingBookings': 0,
        'cancelledBookings': 0,
        'totalRevenue': 0.0,
      };
    }
  }

  // Get all bookings for admin
  Future<List<Map<String, dynamic>>> getAllBookings() async {
    try {
      print('🔍 Getting all bookings from Supabase...');

      // Test query sederhana dulu
      try {
        final simpleResponse = await _supabase.from('bookings').select('*');
        print(
            '📊 Simple query result: ${(simpleResponse as List).length} bookings');
      } catch (e) {
        print('❌ Error with simple query: $e');
      }

      // Test query dengan join
      final response = await _supabase
          .from('bookings')
          .select('*')
          .order('created_at', ascending: false);

      print('📊 Raw response from getAllBookings: $response');
      print('📊 Total bookings found: ${(response as List).length}');

      // Debug: cek setiap booking dari response
      for (int i = 0; i < (response as List).length; i++) {
        final booking = (response as List)[i];
        print('📊 Raw booking $i:');
        print('  - Field ID: ${booking['field_id']}');
        print('  - User ID: ${booking['user_id']}');
        print('  - Fields data: ${booking['fields']}');
        print('  - Users data: ${booking['users']}');
        print('  - Status: ${booking['status']}');
      }

      final bookings =
          await Future.wait((response as List).map((booking) async {
        print(
            '📊 Processing booking - Status: ${booking['status']} - Created: ${booking['created_at']}');
        print('📊 Bukti pembayaran URL: ${booking['bukti_pembayaran_url']}');

        // Format price with dots
        double price;
        if (booking['total_price'] is String) {
          price = double.tryParse(booking['total_price']) ?? 0.0;
        } else if (booking['total_price'] is num) {
          price = (booking['total_price'] as num).toDouble();
        } else {
          price = 0.0;
        }

        String formattedPrice =
            'Rp. ${price.toInt().toString().replaceAllMapped(
                  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                  (Match match) => '${match[1]}.',
                )}';

        // Get field info from fields table
        String fieldName = 'Lapangan Tidak Diketahui';
        String fieldType = 'Unknown';
        double fieldPrice = 0.0;

        try {
          print('🔍 Looking for field with ID: ${booking['field_id']}');

          // Cek dulu apakah field ada
          final allFields = await _supabase.from('fields').select('id, name');
          print('📊 All available fields: $allFields');

          final fieldResponse = await _supabase
              .from('fields')
              .select('name, type, price')
              .eq('id', booking['field_id'])
              .single();

          fieldName = fieldResponse['name'] ?? 'Lapangan Tidak Diketahui';
          fieldType = fieldResponse['type'] ?? 'Unknown';
          fieldPrice = (fieldResponse['price'] as num?)?.toDouble() ?? 0.0;

          print('✅ Found field: $fieldName ($fieldType) - Rp $fieldPrice');
        } catch (e) {
          print('❌ Error getting field info for ID ${booking['field_id']}: $e');
        }

        // Get user name from profiles table
        String userName = 'User Tidak Diketahui';
        try {
          final userResponse = await _supabase
              .from('profiles')
              .select('name')
              .eq('id', booking['user_id'])
              .single();

          userName = userResponse['name'] ?? 'User Tidak Diketahui';
          print('🔍 User name: $userName for user_id: ${booking['user_id']}');
        } catch (e) {
          print('❌ Error getting user info: $e');
        }

        // Format tanggal dan waktu
        String formattedDate = '';
        String formattedTime = '';

        if (booking['booking_date'] != null) {
          try {
            final date = DateTime.parse(booking['booking_date']);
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

            formattedDate =
                '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
          } catch (e) {
            formattedDate =
                booking['booking_date'] ?? 'Tanggal Tidak Diketahui';
          }
        }

        formattedTime = booking['time_slot'] ?? 'Waktu Tidak Diketahui';

        return {
          ...Map<String, dynamic>.from(booking),
          'total_price_formatted': formattedPrice,
          'fieldName': fieldName,
          'fieldType': fieldType,
          'fieldPrice': fieldPrice,
          'userName': userName,
          'formatted_date': formattedDate,
          'formatted_time': formattedTime,
          'bukti_pembayaran_url': booking['bukti_pembayaran_url'],
        };
      }));

      print('✅ Processed ${bookings.length} all bookings');
      print('📊 Final all bookings data: $bookings');
      return bookings;
    } catch (e) {
      print('❌ Error getting all bookings: $e');
      return [];
    }
  }

  // Update booking status
  Future<bool> updateBookingStatus(String bookingId, String status) async {
    try {
      print('📝 Updating booking status: $bookingId -> $status');

      final response = await _supabase
          .from('bookings')
          .update({
            'status': status,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', bookingId)
          .select();

      print('✅ Booking status updated successfully: $response');
      return true;
    } catch (e) {
      print('❌ Error updating booking status: $e');
      return false;
    }
  }

  // Cancel booking
  Future<bool> cancelBooking(String bookingId) async {
    try {
      await _supabase
          .from('bookings')
          .update({'status': 'cancelled'}).eq('id', bookingId);

      print('✅ Booking cancelled successfully');
      return true;
    } catch (e) {
      print('❌ Error cancelling booking: $e');
      return false;
    }
  }

  // Get booking by ID
  Future<Map<String, dynamic>?> getBookingById(String bookingId) async {
    try {
      final response = await _supabase
          .from('bookings')
          .select('*, fields(*)')
          .eq('id', bookingId)
          .single();

      return Map<String, dynamic>.from(response);
    } catch (e) {
      print('❌ Error getting booking by ID: $e');
      return null;
    }
  }

  // Get current user ID
  String? getCurrentUserId() {
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        print('✅ Current user found: ${user.id}');
        return user.id;
      } else {
        print('❌ No current user found');
        return null;
      }
    } catch (e) {
      print('❌ Error getting current user ID: $e');
      return null;
    }
  }

  // Get valid field ID from database
  Future<String?> getValidFieldId(String fieldName) async {
    try {
      final response = await _supabase
          .from('fields')
          .select('id')
          .eq('name', fieldName)
          .maybeSingle();

      if (response != null) {
        return response['id']?.toString();
      }
      return null;
    } catch (e) {
      print('❌ Error getting field ID: $e');
      return null;
    }
  }

  // Check if a time slot is available
  Future<bool> isTimeSlotAvailable(
      String fieldId, DateTime date, String timeSlot) async {
    try {
      final response = await _supabase
          .from('bookings')
          .select('id')
          .eq('field_id', fieldId)
          .eq('booking_date', date.toIso8601String().split('T')[0])
          .eq('time_slot', timeSlot)
          .eq('status', 'confirmed');

      return (response as List).isEmpty;
    } catch (e) {
      print('❌ Error checking time slot availability: $e');
      return false;
    }
  }

  // Get booking statistics for admin dashboard
  Future<Map<String, dynamic>> getBookingStatistics() async {
    try {
      print('🔍 Getting booking statistics from Supabase...');
      final allBookings = await _supabase.from('bookings').select('*');
      final bookings = allBookings as List;

      print('📊 Raw statistics data: $bookings');
      print('📊 Total bookings found: ${bookings.length}');

      int totalBookings = bookings.length;
      int activeBookings =
          bookings.where((b) => b['status'] == 'confirmed').length;
      int completedBookings =
          bookings.where((b) => b['status'] == 'completed').length;
      int pendingBookings =
          bookings.where((b) => b['status'] == 'pending').length;

      print('📊 Bookings by status:');
      print('  - Total: $totalBookings');
      print('  - Active (confirmed): $activeBookings');
      print('  - Completed: $completedBookings');
      print('  - Pending: $pendingBookings');

      // Calculate total revenue (all confirmed and completed bookings)
      double totalRevenue = 0.0;

      // Calculate yearly revenue (bookings from current year only)
      double yearlyRevenue = 0.0;
      final currentYear = DateTime.now().year;

      for (var booking in bookings) {
        if (booking['status'] == 'confirmed' ||
            booking['status'] == 'completed') {
          double price;
          if (booking['total_price'] is String) {
            price = double.tryParse(booking['total_price']) ?? 0.0;
          } else if (booking['total_price'] is num) {
            price = (booking['total_price'] as num).toDouble();
          } else {
            price = 0.0;
          }
          totalRevenue += price;

          // Check if booking is from current year
          try {
            DateTime bookingDate = DateTime.parse(booking['created_at']);
            if (bookingDate.year == currentYear) {
              yearlyRevenue += price;
            }
          } catch (e) {
            print('❌ Error parsing booking date: $e');
            // If date parsing fails, assume it's current year
            yearlyRevenue += price;
          }
        }
      }

      final result = {
        'totalBookings': totalBookings,
        'activeBookings': activeBookings,
        'completedBookings': completedBookings,
        'pendingBookings': pendingBookings,
        'totalRevenue': totalRevenue,
        'yearlyRevenue': yearlyRevenue, // Add yearly revenue
        'currentYear': currentYear,
      };

      print('📊 Final statistics result: $result');
      print('💰 Total Revenue: ${formatCurrency(totalRevenue)}');
      print('💰 Yearly Revenue: ${formatCurrency(yearlyRevenue)}');
      print('📅 Current Year: $currentYear');
      return result;
    } catch (e) {
      print('❌ Error getting booking statistics: $e');
      return {
        'totalBookings': 0,
        'activeBookings': 0,
        'completedBookings': 0,
        'pendingBookings': 0,
        'totalRevenue': 0.0,
        'yearlyRevenue': 0.0,
        'currentYear': DateTime.now().year,
      };
    }
  }

  // Get yearly revenue specifically for target service
  Future<double> getYearlyRevenue() async {
    try {
      print('🔍 Getting yearly revenue from Supabase...');
      final allBookings = await _supabase.from('bookings').select('*');
      final bookings = allBookings as List;

      double yearlyRevenue = 0.0;
      final currentYear = DateTime.now().year;

      for (var booking in bookings) {
        if (booking['status'] == 'confirmed' ||
            booking['status'] == 'completed') {
          double price;
          if (booking['total_price'] is String) {
            price = double.tryParse(booking['total_price']) ?? 0.0;
          } else if (booking['total_price'] is num) {
            price = (booking['total_price'] as num).toDouble();
          } else {
            price = 0.0;
          }

          // Check if booking is from current year
          try {
            DateTime bookingDate = DateTime.parse(booking['created_at']);
            if (bookingDate.year == currentYear) {
              yearlyRevenue += price;
            }
          } catch (e) {
            print('❌ Error parsing booking date: $e');
            // If date parsing fails, assume it's current year
            yearlyRevenue += price;
          }
        }
      }

      print('💰 Yearly Revenue: ${formatCurrency(yearlyRevenue)}');
      return yearlyRevenue;
    } catch (e) {
      print('❌ Error getting yearly revenue: $e');
      return 0.0;
    }
  }

  // Get recent bookings for admin dashboard
  Future<List<Map<String, dynamic>>> getRecentBookings({int limit = 5}) async {
    try {
      print('🔍 Getting recent bookings from Supabase...');
      print('🔍 Using limit: $limit');

      // Test connection first
      try {
        final testResponse =
            await _supabase.from('bookings').select('count').limit(1);
        print('✅ Can read from bookings table: $testResponse');
      } catch (e) {
        print('❌ Cannot read from bookings table: $e');
        return [];
      }

      // Get bookings without join first
      final response = await _supabase
          .from('bookings')
          .select('*')
          .order('created_at', ascending: false)
          .limit(limit);

      print('📊 Raw response from Supabase: $response');
      print('📊 Response type: ${response.runtimeType}');
      print('📊 Total bookings found: ${(response as List).length}');

      if ((response as List).isEmpty) {
        print('⚠️ No bookings found in database');
        return [];
      }

      final bookings =
          await Future.wait((response as List).map((booking) async {
        print(
            '📊 Processing booking - Status: ${booking['status']} - Created: ${booking['created_at']}');
        print('🔍 Booking data: $booking');

        // Format price with dots
        double price;
        if (booking['total_price'] is String) {
          price = double.tryParse(booking['total_price']) ?? 0.0;
        } else if (booking['total_price'] is num) {
          price = (booking['total_price'] as num).toDouble();
        } else {
          price = 0.0;
        }

        String formattedPrice =
            'Rp. ${price.toInt().toString().replaceAllMapped(
                  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                  (Match match) => '${match[1]}.',
                )}';

        // Get field info from database using field_id
        String fieldName = 'Lapangan Tidak Diketahui';
        String fieldType = 'Unknown';
        double fieldPrice = 0.0;

        try {
          // Ambil data lapangan dari database
          final fieldResponse = await _supabase
              .from('fields')
              .select('name, type, price')
              .eq('id', booking['field_id'])
              .single();

          fieldName = fieldResponse['name'] ?? 'Lapangan Tidak Diketahui';
          fieldType = fieldResponse['type'] ?? 'Unknown';
          fieldPrice = (fieldResponse['price'] ?? 0.0).toDouble();
        } catch (e) {
          print('❌ Error getting field info: $e');
        }

        // Get user name from user_id - ambil dari database profiles berdasarkan user_id di booking
        String userName =
            'User Tidak Diketahui'; // Default ke user yang tidak diketahui

        try {
          // Ambil data user dari database profiles berdasarkan user_id yang ada di booking
          final userResponse = await _supabase
              .from('profiles')
              .select('name')
              .eq('id', booking['user_id'])
              .single();

          userName = userResponse['name'] ?? 'User Tidak Diketahui';
          print(
              '🔍 Found user name: $userName for user_id: ${booking['user_id']}');
        } catch (e) {
          print(
              '❌ Error getting user info for user_id ${booking['user_id']}: $e');

          // Fallback: coba ambil dari tabel users jika ada
          try {
            final userResponse = await _supabase
                .from('users')
                .select('name')
                .eq('id', booking['user_id'])
                .single();

            userName = userResponse['name'] ?? 'User Tidak Diketahui';
            print('🔍 Found user name from users table: $userName');
          } catch (e2) {
            print('❌ Error getting user info from users table: $e2');
            userName = 'User Tidak Diketahui';
          }
        }

        final processedBooking = {
          'bookingId':
              booking['id'], // Untuk fungsi update, tidak ditampilkan di UI
          'fieldName': fieldName,
          'fieldType': fieldType,
          'fieldPrice': fieldPrice,
          'userName': userName,
          'date': booking['booking_date'],
          'time': booking['time_slot'],
          'price': formattedPrice,
          'status': booking['status'],
          'createdAt': booking['created_at'],
        };

        print('🔍 Processed booking: $processedBooking');
        return processedBooking;
      }));

      print('✅ Processed ${bookings.length} recent bookings');
      print('📊 Final bookings data: $bookings');
      print('📊 Returning ${bookings.length} bookings to admin dashboard');
      return bookings;
    } catch (e) {
      print('❌ Error getting recent bookings: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('❌ Error details: ${e.toString()}');
      return [];
    }
  }

  // Clear all data (for testing)
  Future<void> clearAllData() async {
    try {
      await _supabase
          .from('bookings')
          .delete()
          .neq('id', '00000000-0000-0000-0000-000000000000');
      print('✅ All booking data cleared');
    } catch (e) {
      print('❌ Error clearing all data: $e');
    }
  }

  // Get field name and price from field_id
  Map<String, dynamic> _getFieldInfo(String? fieldId) {
    if (fieldId == null) {
      return {'name': 'Lapangan Tidak Diketahui', 'price': 0.0};
    }

    // Mapping field_id to field names dan harga sesuai dengan aplikasi
    switch (fieldId) {
      case 'b646369d-c6cd-4f97-ae14-1d9e74204bb6':
        return {'name': 'Gedung Indoor', 'price': 1500000.0, 'type': 'Basket'};
      case '5e41eea0-aef3-4112-9152-33a712078393':
        return {
          'name': 'Training Soccer',
          'price': 5000000.0,
          'type': 'Futsal'
        };
      case 'c8f9d1a2-e4b5-4c6d-8e7f-9a0b1c2d3e4f':
        return {'name': 'SJH', 'price': 350000000.0, 'type': 'Voli'};
      default:
        return {
          'name': 'Lapangan ${fieldId.substring(0, 8)}...',
          'price': 0.0,
          'type': 'Unknown'
        };
    }
  }

  // Get user name from user_id - menggunakan nama user yang login
  String _getUserName(String? userId) {
    if (userId == null) return 'User Tidak Diketahui';

    // Ambil nama user dari auth session
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        // Gunakan email sebagai nama user
        String email = user.email ?? '';
        if (email.isNotEmpty) {
          // Ambil nama dari email (sebelum @)
          String name = email.split('@')[0];
          return name;
        }
      }
    } catch (e) {
      print('❌ Error getting user name: $e');
    }

    // Fallback jika tidak bisa ambil nama user
    return 'User';
  }

  // Format currency
  String formatCurrency(dynamic amount) {
    if (amount == null) return 'Rp 0';

    double numericAmount;
    if (amount is num) {
      numericAmount = amount.toDouble();
    } else if (amount is String) {
      String cleanAmount = amount.replaceAll(RegExp(r'Rp\.?\s*'), '');
      cleanAmount = cleanAmount.replaceAll('.', '');
      cleanAmount = cleanAmount.replaceAll(RegExp(r'[^0-9]'), '');
      numericAmount = double.tryParse(cleanAmount) ?? 0.0;
    } else {
      numericAmount = 0.0;
    }

    // Format with dots for thousands separator
    String formatted = numericAmount.toInt().toString();
    formatted = formatted.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );

    return 'Rp $formatted';
  }

  // Format currency with custom format
  String formatCurrencyWithDots(dynamic amount) {
    if (amount == null) return 'Rp 0';

    double numericAmount;
    if (amount is num) {
      numericAmount = amount.toDouble();
    } else if (amount is String) {
      String cleanAmount = amount.replaceAll(RegExp(r'Rp\.?\s*'), '');
      cleanAmount = cleanAmount.replaceAll('.', '');
      cleanAmount = cleanAmount.replaceAll(RegExp(r'[^0-9]'), '');
      numericAmount = double.tryParse(cleanAmount) ?? 0.0;
    } else {
      numericAmount = 0.0;
    }

    // Format with dots for thousands separator
    String formatted = numericAmount.toInt().toString();
    formatted = formatted.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );

    return 'Rp $formatted';
  }
}
