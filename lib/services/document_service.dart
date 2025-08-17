import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;

class DocumentService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<String> uploadDocument(File file, String bookingId) async {
    try {
      final fileName = path.basename(file.path);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension = path.extension(file.path);
      final newFileName = 'booking_${bookingId}_${timestamp}$fileExtension';
      final filePath = 'documents/$newFileName';

      await _supabase.storage.from('documents').upload(
            filePath,
            file,
            fileOptions: const FileOptions(
              cacheControl: '3600',
              upsert: false,
            ),
          );

      final publicUrl =
          _supabase.storage.from('documents').getPublicUrl(filePath);
      return publicUrl;
    } catch (e) {
      throw Exception('Gagal upload dokumen: ${e.toString()}');
    }
  }

  Future<List<String>> uploadMultipleDocuments(
      List<File> files, String bookingId) async {
    final List<String> uploadedUrls = [];

    for (final file in files) {
      final url = await uploadDocument(file, bookingId);
      uploadedUrls.add(url);
    }

    return uploadedUrls;
  }

  Future<void> saveBookingDocuments(String bookingId, List<String> documentUrls,
      List<String> documentNames) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      print('Saving documents for booking ID: $bookingId'); // Debugging line
      print('Document URLs: $documentUrls'); // Debugging line
      print('Document Names: $documentNames'); // Debugging line

      final documents = documentUrls.asMap().entries.map((entry) {
        final index = entry.key;
        final url = entry.value;
        return {
          'booking_id': bookingId,
          'document_url': url,
          'document_name': documentNames[index],
          'uploaded_by': userId,
          'file_type': 'recommendation',
          'is_user_upload': false,
        };
      }).toList();

      await _supabase.from('booking_documents').insert(documents);
      print('Documents saved successfully.'); // Debugging line
    } catch (e) {
      print('Error saving documents: ${e.toString()}'); // Debugging line
      throw Exception('Gagal menyimpan dokumen: ${e.toString()}');
    }
  }

  Future<void> saveUserUploadDocuments(
      String bookingId,
      List<String> documentUrls,
      List<String> documentNames,
      List<String> originalFilenames) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final documents = documentUrls.asMap().entries.map((entry) {
        final index = entry.key;
        final url = entry.value;
        return {
          'booking_id': bookingId,
          'document_url': url,
          'document_name': documentNames[index],
          'original_filename': originalFilenames[index],
          'uploaded_by': userId,
          'file_type': 'user_upload',
          'is_user_upload': true,
        };
      }).toList();

      await _supabase.from('booking_documents').insert(documents);
    } catch (e) {
      throw Exception('Gagal menyimpan dokumen user: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getBookingDocuments(
      String bookingId) async {
    try {
      final response = await _supabase
          .from('booking_documents')
          .select()
          .eq('booking_id', bookingId)
          .order('uploaded_at', ascending: false);

      return response;
    } catch (e) {
      throw Exception('Gagal mengambil dokumen: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getUserUploadDocuments(
      String bookingId) async {
    try {
      final response = await _supabase
          .from('booking_documents')
          .select()
          .eq('booking_id', bookingId)
          .eq('is_user_upload', true)
          .order('uploaded_at', ascending: false);

      return response;
    } catch (e) {
      throw Exception('Gagal mengambil dokumen user: ${e.toString()}');
    }
  }

  Future<List<Map<String, dynamic>>> getRecommendationDocuments(
      String bookingId) async {
    try {
      final response = await _supabase
          .from('booking_documents')
          .select()
          .eq('booking_id', bookingId)
          .eq('is_user_upload', false)
          .order('uploaded_at', ascending: false);

      return response;
    } catch (e) {
      throw Exception('Gagal mengambil dokumen rekomendasi: ${e.toString()}');
    }
  }

  Future<void> deleteDocument(String documentId) async {
    try {
      await _supabase.from('booking_documents').delete().eq('id', documentId);
    } catch (e) {
      throw Exception('Gagal menghapus dokumen: ${e.toString()}');
    }
  }
}
