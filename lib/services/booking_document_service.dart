import 'package:supabase_flutter/supabase_flutter.dart';

class BookingDocumentService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Update null recommendation_document_url with existing document URLs from storage
  Future<int> updateNullRecommendationDocumentUrls() async {
    try {
      print('🔄 Memperbarui recommendation_document_url yang null...');

      // 1. Ambil semua booking dengan recommendation_document_url null
      final nullBookings = await _supabase
          .from('bookings')
          .select('id, field_id, booking_date, time_slot')
          .isFilter('recommendation_document_url', null);

      if (nullBookings.isEmpty) {
        print('✅ Tidak ada booking dengan recommendation_document_url null');
        return 0;
      }

      print('📊 Ditemukan ${nullBookings.length} booking dengan URL null');

      int updatedCount = 0;

      // 2. Untuk setiap booking, cari dokumen yang sesuai di storage
      for (final booking in nullBookings) {
        final bookingId = booking['id'].toString();
        final fieldId = booking['field_id'].toString();
        final bookingDate = booking['booking_date'].toString();

        // Cari dokumen rekomendasi yang sesuai di storage
        final documents = await _supabase
            .from('documents')
            .select('document_url, document_name')
            .eq('booking_id', bookingId)
            .like('document_name', '%rekomendasi%')
            .limit(1);

        if (documents.isNotEmpty) {
          final documentUrl = documents[0]['document_url'];

          // Update recommendation_document_url
          await _supabase.from('bookings').update(
              {'recommendation_document_url': documentUrl}).eq('id', bookingId);

          updatedCount++;
          print('✅ Updated booking $bookingId with URL: $documentUrl');
        }
      }

      return updatedCount;
    } catch (e) {
      print('❌ Error memperbarui recommendation_document_url: $e');
      return 0;
    }
  }
}
