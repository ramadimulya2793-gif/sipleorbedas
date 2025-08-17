import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class CompensationVoucherService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Create compensation voucher with proper error handling for RLS
  Future<Map<String, dynamic>?> createCompensationVoucher({
    required String userId,
    required String bookingId,
  }) async {
    try {
      print(
          '🎯 Creating compensation voucher for user: $userId, booking: $bookingId');

      // Check current user authentication
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        print('❌ No authenticated user found');
        return null;
      }

      // Generate voucher details
      final String code = _generateVoucherCode();
      final DateTime expiresAt = DateTime.now().add(const Duration(days: 5));
      const String description =
          'Voucher Kompensasi untuk 2 jam bermain sebagai ganti booking yang dibatalkan oleh Pimpinan.';

      // Prepare voucher data
      final voucherData = {
        'user_id': userId,
        'booking_id_override': bookingId,
        'code': code,
        'description': description,
        'expires_at': expiresAt.toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
        'created_by': currentUser.id,
        'status': 'active',
      };

      print('📊 Voucher data to insert: $voucherData');

      // Attempt to create voucher
      final response = await _supabase
          .from('compensation_vouchers')
          .insert(voucherData)
          .select();

      if (response.isNotEmpty) {
        print('✅ Successfully created compensation voucher: ${response[0]}');
        return response[0];
      }

      return null;
    } catch (e) {
      print('❌ Error creating compensation voucher: $e');

      // Handle specific RLS error
      if (e.toString().contains('42501') ||
          e.toString().contains('row-level security') ||
          e.toString().contains('violates row-level security')) {
        print('🔒 RLS Policy violation detected');
        print('🔍 This requires admin privileges or policy adjustment');

        // Log the error for debugging
        _logRLSError(userId, bookingId, e.toString());

        // Return a user-friendly error
        return null;
      }

      return null;
    }
  }

  /// Check if current user has admin privileges
  Future<bool> isAdmin() async {
    try {
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) return false;

      final response = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', currentUser.id)
          .single();

      return response['role'] == 'admin';
    } catch (e) {
      print('❌ Error checking admin role: $e');
      return false;
    }
  }

  /// Get compensation vouchers for a specific user with expiry within 5 days
  Future<List<Map<String, dynamic>>> getUserCompensationVouchers(
      String userId) async {
    try {
      final response = await _supabase
          .from('compensation_vouchers')
          .select('*, profiles!compensation_vouchers_user_id_fkey(name)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('❌ Error getting user compensation vouchers: $e');
      return [];
    }
  }

  /// Get all compensation vouchers (admin only)
  Future<List<Map<String, dynamic>>> getAllCompensationVouchers() async {
    try {
      final response = await _supabase
          .from('compensation_vouchers')
          .select('*, profiles(name), bookings(*)')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('❌ Error getting all compensation vouchers: $e');
      return [];
    }
  }

  /// Validate voucher code
  Future<Map<String, dynamic>?> validateVoucher(String code) async {
    try {
      final response = await _supabase
          .from('compensation_vouchers')
          .select('*')
          .eq('code', code)
          .eq('status', 'active')
          .single();

      final expiresAt = DateTime.parse(response['expires_at']);
      if (expiresAt.isAfter(DateTime.now())) {
        return response;
      }
      return null;
    } catch (e) {
      print('❌ Error validating voucher: $e');
      return null;
    }
  }

  /// Mark voucher as used
  Future<bool> markVoucherAsUsed(String voucherId) async {
    try {
      await _supabase
          .from('compensation_vouchers')
          .update({'status': 'used'}).eq('id', voucherId);

      return true;
    } catch (e) {
      print('❌ Error marking voucher as used: $e');
      return false;
    }
  }

  /// Generate unique voucher code
  String _generateVoucherCode() {
    final random = Random();
    final timestamp =
        DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    final randomPart = random.nextInt(9999).toString().padLeft(4, '0');
    return 'COMP-$timestamp-$randomPart';
  }

  /// Log RLS errors for debugging
  void _logRLSError(String userId, String bookingId, String error) {
    print('🔒 RLS Error Details:');
    print('   User ID: $userId');
    print('   Booking ID: $bookingId');
    print('   Error: $error');
    print('   Timestamp: ${DateTime.now()}');
  }

  /// Get RLS policy information (for debugging)
  Future<void> checkRLSPolicies() async {
    try {
      print('🔍 Checking RLS policies for compensation_vouchers...');

      // This would typically be done via Supabase dashboard
      // The actual fix needs to be done with SQL like:
      /*
      -- Enable RLS
      ALTER TABLE compensation_vouchers ENABLE ROW LEVEL SECURITY;

      -- Create policy for admin users
      CREATE POLICY "Allow admin to manage vouchers" ON compensation_vouchers
      FOR ALL USING (
        auth.uid() IN (SELECT id FROM profiles WHERE role = 'admin')
      );

      -- Create policy for users to view their own vouchers
      CREATE POLICY "Users can view own vouchers" ON compensation_vouchers
      FOR SELECT USING (auth.uid() = user_id);
      */

      print('🔍 RLS policies need to be configured in Supabase dashboard');
    } catch (e) {
      print('❌ Error checking RLS policies: $e');
    }
  }
}
