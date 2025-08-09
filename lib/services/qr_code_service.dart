import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

class QRCodeService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Generate random QR code
  String _generateRandomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
          8, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  // Create QR code for booking
  Future<Map<String, dynamic>> createQRCodeForBooking(String bookingId) async {
    try {
      print('🔍 Creating QR code for booking: $bookingId');

      // Generate unique random code
      String qrCode;
      bool isUnique = false;
      int attempts = 0;
      const maxAttempts = 10;

      do {
        qrCode = _generateRandomCode();
        attempts++;

        // Check if QR code already exists
        final existingQR = await _supabase
            .from('qr_codes')
            .select('id')
            .eq('qr_code', qrCode)
            .maybeSingle();

        if (existingQR == null) {
          isUnique = true;
        } else {
          print('⚠️ QR code $qrCode already exists, generating new one...');
        }
      } while (!isUnique && attempts < maxAttempts);

      if (!isUnique) {
        throw Exception(
            'Gagal membuat QR code unik setelah $maxAttempts percobaan');
      }

      // Create QR code record in database
      final qrCodeData = {
        'booking_id': bookingId,
        'qr_code': qrCode,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
        'expires_at':
            DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      };

      final response =
          await _supabase.from('qr_codes').insert(qrCodeData).select().single();

      print('✅ QR code created: $qrCode for booking: $bookingId');
      return Map<String, dynamic>.from(response);
    } catch (e) {
      print('❌ Error creating QR code: $e');
      rethrow;
    }
  }

  // Get QR code for booking
  Future<Map<String, dynamic>?> getQRCodeForBooking(String bookingId) async {
    try {
      print('🔍 Getting QR code for booking: $bookingId');

      final response = await _supabase
          .from('qr_codes')
          .select('*')
          .eq('booking_id', bookingId)
          .eq('is_active', true)
          .maybeSingle();

      if (response != null) {
        print('✅ QR code found: ${response['qr_code']}');
        return Map<String, dynamic>.from(response);
      } else {
        print('⚠️ No QR code found for booking: $bookingId');
        return null;
      }
    } catch (e) {
      print('❌ Error getting QR code: $e');
      return null;
    }
  }

  // Verify QR code
  Future<Map<String, dynamic>?> verifyQRCode(String qrCode) async {
    try {
      print('🔍 Verifying QR code: $qrCode');

      final response = await _supabase
          .from('qr_codes')
          .select('*, bookings(*)')
          .eq('qr_code', qrCode)
          .eq('is_active', true)
          .maybeSingle();

      if (response != null) {
        final expiresAt = DateTime.parse(response['expires_at']);
        final now = DateTime.now();

        if (now.isAfter(expiresAt)) {
          print('❌ QR code expired: $qrCode');
          return null;
        }

        print('✅ QR code verified: $qrCode');
        return Map<String, dynamic>.from(response);
      } else {
        print('❌ QR code not found or inactive: $qrCode');
        return null;
      }
    } catch (e) {
      print('❌ Error verifying QR code: $e');
      return null;
    }
  }

  // Deactivate QR code
  Future<bool> deactivateQRCode(String qrCode) async {
    try {
      print('🔍 Deactivating QR code: $qrCode');

      final response = await _supabase
          .from('qr_codes')
          .update({'is_active': false}).eq('qr_code', qrCode);

      print('✅ QR code deactivated: $qrCode');
      return true;
    } catch (e) {
      print('❌ Error deactivating QR code: $e');
      return false;
    }
  }

  // Get QR code with booking details
  Future<Map<String, dynamic>?> getQRCodeWithDetails(String qrCode) async {
    try {
      print('🔍 Getting QR code details: $qrCode');

      final response = await _supabase.from('qr_codes').select('''
            *,
            bookings (
              *,
              fields (*),
              users:profiles (*)
            )
          ''').eq('qr_code', qrCode).eq('is_active', true).maybeSingle();

      if (response != null) {
        print('✅ QR code details found');
        return Map<String, dynamic>.from(response);
      } else {
        print('❌ QR code details not found: $qrCode');
        return null;
      }
    } catch (e) {
      print('❌ Error getting QR code details: $e');
      return null;
    }
  }

  // Generate QR code data string
  String generateQRDataString(Map<String, dynamic> qrCodeData) {
    final qrCode = qrCodeData['qr_code'] as String;
    final bookingId = qrCodeData['booking_id'] as String;
    final createdAt = qrCodeData['created_at'] as String;

    return 'SIPELOR:$qrCode:$bookingId:$createdAt';
  }
}
