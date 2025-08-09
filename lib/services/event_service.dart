import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';

class EventService {
  final _supabase = Supabase.instance.client;
  static const String _tableName = 'events';
  static const String _bucketName = 'event-banners'; // Supabase Storage bucket name

  // Fetch all events
  Future<List<Map<String, dynamic>>> getEvents() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select('*')
          .order('start_date', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching events: $e');
      return [];
    }
  }

  // Fetch active events (for display on home page)
  Future<List<Map<String, dynamic>>> getActiveEvents() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select('*')
          .eq('is_active', true)
          .order('start_date', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching active events: $e');
      return [];
    }
  }

  // Add a new event
  Future<Map<String, dynamic>> addEvent({
    required String title,
    String? description,
    Uint8List? imageBytes,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = true,
    String? eventLink,
    String? registrationLink,
    double? price,
  }) async {
    try {
      String? imageUrl;
      if (imageBytes != null) {
        final String path = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        await _supabase.storage.from(_bucketName).uploadBinary(path, imageBytes);
        imageUrl = _supabase.storage.from(_bucketName).getPublicUrl(path);
      }

      final newEvent = {
        'title': title,
        'description': description,
        'image_url': imageUrl,
        'start_date': startDate.toIso8601String(), // Use ISO 8601 for timestampz
        'end_date': endDate.toIso8601String(),     // Use ISO 8601 for timestampz
        'is_active': isActive,
        'event_link': eventLink,
        'registration_link': registrationLink,
        'price': price,
      };

      final response = await _supabase.from(_tableName).insert(newEvent).select();

      return {
        'success': true,
        'message': 'Event berhasil ditambahkan',
        'event': response[0],
      };
    } catch (e) {
      print('Error adding event: $e');
      return {
        'success': false,
        'message': 'Gagal menambahkan event: $e',
      };
    }
  }

  // Update an existing event
  Future<Map<String, dynamic>> updateEvent({
    required String id,
    required String title,
    String? description,
    Uint8List? imageBytes,
    String? existingImageUrl,
    required DateTime startDate,
    required DateTime endDate,
    required bool isActive,
    String? eventLink,
    String? registrationLink,
    double? price,
  }) async {
    try {
      String? imageUrl = existingImageUrl;
      if (imageBytes != null) {
        // Delete old image if exists
        if (existingImageUrl != null && existingImageUrl.isNotEmpty) {
          final oldPath = existingImageUrl.split('/').last; // Assuming path is just filename
          await _supabase.storage.from(_bucketName).remove([oldPath]);
        }
        final String path = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        await _supabase.storage.from(_bucketName).uploadBinary(path, imageBytes);
        imageUrl = _supabase.storage.from(_bucketName).getPublicUrl(path);
      }

      final updatedEvent = {
        'title': title,
        'description': description,
        'image_url': imageUrl,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'is_active': isActive,
        'event_link': eventLink,
        'registration_link': registrationLink,
        'price': price,
      };

      final response = await _supabase
          .from(_tableName)
          .update(updatedEvent)
          .eq('id', id)
          .select();

      return {
        'success': true,
        'message': 'Event berhasil diperbarui',
        'event': response[0],
      };
    } catch (e) {
      print('Error updating event: $e');
      return {
        'success': false,
        'message': 'Gagal memperbarui event: $e',
      };
    }
  }

  // Delete an event
  Future<Map<String, dynamic>> deleteEvent(String id) async {
    try {
      // Optionally delete image from storage
      final event = await _supabase.from(_tableName).select('image_url').eq('id', id).single();
      if (event['image_url'] != null && event['image_url'].isNotEmpty) {
        final path = event['image_url'].split('/').last;
        await _supabase.storage.from(_bucketName).remove([path]);
      }

      await _supabase.from(_tableName).delete().eq('id', id);

      return {
        'success': true,
        'message': 'Event berhasil dihapus',
      };
    } catch (e) {
      print('Error deleting event: $e');
      return {
        'success': false,
        'message': 'Gagal menghapus event: $e',
      };
    }
  }
}
