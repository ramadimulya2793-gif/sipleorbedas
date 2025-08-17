import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class VoucherService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Method to create a new compensation voucher
  Future<Map<String, dynamic>?> createCompensationVoucher({
    required String userId,
    required String bookingId, // Changed from int to String
  }) async {
    try {
      print('Creating compensation voucher for user: $userId, booking: $bookingId');

      final String code = _generateVoucherCode();
      final DateTime expiresAt = DateTime.now().add(const Duration(days: 30));
      const String description = 'Voucher Kompensasi untuk 2 jam bermain sebagai ganti booking yang dibatalkan oleh Pimpinan.';

      final response = await _supabase.from('compensation_vouchers').insert({
        'user_id': userId,
        'booking_id_override': bookingId,
        'code': code,
        'description': description,
        'expires_at': expiresAt.toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      }).select();

      if (response.isNotEmpty) {
        print('✅ Successfully created compensation voucher: ${response[0]}');
        return response[0];
      }
      return null;
    } catch (e) {
      print('❌ Error creating compensation voucher: $e');
      return null;
    }
  }

  // Helper to generate a unique voucher code
  String _generateVoucherCode() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    final randomPart = random.nextInt(9999).toString().padLeft(4, '0');
    return 'COMP-$timestamp-$randomPart';
  }

  // Get all compensation vouchers
  Future<List<Map<String, dynamic>>> getAllVouchers() async {
    try {
      final response = await _supabase
          .from('compensation_vouchers')
          .select('*, profiles(name)')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('❌ Error getting all vouchers: $e');
      return [];
    }
  }
}
