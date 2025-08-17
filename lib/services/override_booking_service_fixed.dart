import 'package:supabase_flutter/supabase_flutter.dart';
import 'compensation_voucher_service.dart';

class OverrideBookingService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final CompensationVoucherService _voucherService =
      CompensationVoucherService();

  /// Override booking dan buat voucher otomatis
  Future<bool> overrideBookingAndCreateVoucher({
    required String bookingId,
    required String userId,
    String? reason,
  }) async {
    try {
      print('🔄 Override booking: $bookingId untuk user: $userId');

      // 1. Update status booking menjadi 'Overridden'
      await _supabase.from('bookings').update({
        'status': 'Overridden',
        'updated_at': DateTime.now().toIso8601String(),
        'override_reason': reason ?? 'Dibatalkan oleh admin',
      }).eq('id', bookingId);

      // 2. Buat voucher kompensasi otomatis
      final voucher = await _voucherService.createCompensationVoucher(
        userId: userId,
        bookingId: bookingId,
      );

      if (voucher != null) {
        print('✅ Voucher kompensasi berhasil dibuat: ${voucher['code']}');

        // 3. Kirim notifikasi ke user
        await _sendOverrideNotification(userId, bookingId, voucher['code']);

        return true;
      } else {
        print('❌ Gagal membuat voucher kompensasi');
        return false;
      }
    } catch (e) {
      print('❌ Error override booking: $e');
      return false;
    }
  }

  /// Kirim notifikasi ke user saat booking di-override
  Future<void> _sendOverrideNotification(
    String userId,
    String bookingId,
    String voucherCode,
  ) async {
    try {
      await _supabase.from('notifications').insert({
        'user_id': userId,
        'title': 'Booking Dibatalkan - Voucher Kompensasi',
        'message': 'Booking Anda telah dibatalkan oleh admin. '
            'Anda mendapatkan voucher kompensasi: $voucherCode '
            'yang dapat digunakan untuk 2 jam bermain.',
        'type': 'booking_override',
        'booking_id': bookingId,
        'voucher_code': voucherCode,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });

      print('✅ Notifikasi override terkirim ke user: $userId');
    } catch (e) {
      print('❌ Error kirim notifikasi: $e');
    }
  }

  /// Cek apakah booking sudah pernah di-override
  Future<bool> isAlreadyOverridden(String bookingId) async {
    try {
      final response = await _supabase
          .from('bookings')
          .select('status')
          .eq('id', bookingId)
          .single();

      return response['status'] == 'Overridden';
    } catch (e) {
      print('❌ Error cek status override: $e');
      return false;
    }
  }

  /// Dapatkan detail booking untuk override
  Future<Map<String, dynamic>?> getBookingForOverride(String bookingId) async {
    try {
      final response = await _supabase
          .from('bookings')
          .select('*, profiles(name, email)')
          .eq('id', bookingId)
          .single();

      return response;
    } catch (e) {
      print('❌ Error ambil detail booking: $e');
      return null;
    }
  }

  /// Override booking dengan konfirmasi (tanpa BuildContext)
  Future<bool> overrideWithConfirmation({
    required String bookingId,
    required String userId,
    String? reason,
  }) async {
    // Cek apakah sudah pernah di-override
    final isOverridden = await isAlreadyOverridden(bookingId);
    if (isOverridden) {
      print('⚠️ Booking sudah pernah di-override');
      return false;
    }

    // Override booking dan buat voucher
    return await overrideBookingAndCreateVoucher(
      bookingId: bookingId,
      userId: userId,
      reason: reason,
    );
  }
}
