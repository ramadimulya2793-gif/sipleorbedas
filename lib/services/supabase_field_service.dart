import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseFieldService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get all fields with ratings using RPC
  Future<List<Map<String, dynamic>>> getAllFieldsWithRatings() async {
    try {
      print('🔍 Fetching fields with ratings from Supabase via RPC...');
      final response = await _supabase.rpc('get_fields_with_ratings');

      final fields =
          (response as List).map((e) => Map<String, dynamic>.from(e)).toList();

      print('📋 Retrieved ${fields.length} fields with ratings');
      for (var field in fields) {
        print(
            '  - ${field['name']} (${field['id']}) - Rating: ${field['average_rating']} (${field['total_reviews']} reviews)');
      }

      return fields;
    } catch (e) {
      print('❌ Error getting all fields with ratings: $e');
      return [];
    }
  }

  // Get all fields stream
  Stream<List<Map<String, dynamic>>> getFieldsStream() {
    return _supabase
        .from('fields')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map(
            (event) => event.map((e) => Map<String, dynamic>.from(e)).toList());
  }

  // Get all fields (non-stream)
  Future<List<Map<String, dynamic>>> getAllFields() async {
    try {
      print('🔍 Fetching fields from Supabase...');
      final response = await _supabase
          .from('fields')
          .select()
          .order('created_at', ascending: false);

      final fields =
          (response as List).map((e) => Map<String, dynamic>.from(e)).toList();

      print('📋 Retrieved ${fields.length} fields from database');
      for (var field in fields) {
        print('  - ${field['name']} (${field['id']}) - ${field['status']}');
      }

      return fields;
    } catch (e) {
      print('❌ Error getting all fields: $e');
      return [];
    }
  }

  // Get available fields stream
  Stream<List<Map<String, dynamic>>> getAvailableFieldsStream() {
    return _supabase
        .from('fields')
        .stream(primaryKey: ['id'])
        .eq('status', 'Available')
        .order('created_at', ascending: false)
        .map(
            (event) => event.map((e) => Map<String, dynamic>.from(e)).toList());
  }

  // Add new field
  Future<Map<String, dynamic>> addField({
    required String name,
    required String type,
    required double price,
    required String description,
    List<String>? imageUrls,
    String status = 'Available',
    String? jenisRetribusi,
    String? category,
  }) async {
    try {
      final response = await _supabase
          .from('fields')
          .insert({
            'name': name,
            'type': type,
            'price': price,
            'description': description,
            'image_url':
                imageUrls?.isNotEmpty == true ? imageUrls!.first : null,
            'images': imageUrls ?? [], // Store full array of images
            'status': status,
            'jenis_retribusi': jenisRetribusi,
            'category': category,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
            'created_by': _supabase.auth.currentUser?.id,
          })
          .select()
          .single();

      return {
        'success': true,
        'data': response,
        'message': 'Lapangan berhasil ditambahkan',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal menambahkan lapangan: $e',
      };
    }
  }

  // Update field
  Future<Map<String, dynamic>> updateField({
    required String id,
    required String name,
    required String type,
    required double price,
    required String description,
    List<String>? imageUrls,
    String? status,
    String? jenisRetribusi,
    String? category,
  }) async {
    try {
      print('🔄 Updating field with ID: $id');
      print(
          '📝 Update data: name=$name, type=$type, price=$price, description=$description, imageUrls=$imageUrls, status=$status, jenisRetribusi=$jenisRetribusi, category=$category');

      final updateData = {
        'name': name,
        'type': type,
        'price': price,
        'description': description,
        'updated_at': DateTime.now().toIso8601String(),
        'jenis_retribusi': jenisRetribusi,
        'category': category,
      };

      // Only add optional fields if they are not null
      if (imageUrls != null && imageUrls.isNotEmpty) {
        updateData['image_url'] = imageUrls.first;
        updateData['images'] = imageUrls; // Store full array of images
      }
      if (status != null) {
        updateData['status'] = status;
      }

      print('📦 Update data to send: $updateData');

      final response = await _supabase
          .from('fields')
          .update(updateData)
          .eq('id', id)
          .select()
          .single();

      print('✅ Field updated successfully: ${response['name']}');

      return {
        'success': true,
        'data': response,
        'message': 'Lapangan berhasil diupdate',
      };
    } catch (e) {
      print('❌ Error updating field: $e');
      return {
        'success': false,
        'message': 'Gagal mengupdate lapangan: $e',
      };
    }
  }

  // Delete field
  Future<Map<String, dynamic>> deleteField(String id) async {
    try {
      await _supabase.from('fields').delete().eq('id', id);

      return {
        'success': true,
        'message': 'Lapangan berhasil dihapus',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal menghapus lapangan: $e',
      };
    }
  }

  // Get field by ID
  Future<Map<String, dynamic>?> getFieldById(String id) async {
    try {
      final response =
          await _supabase.from('fields').select().eq('id', id).single();

      return Map<String, dynamic>.from(response);
    } catch (e) {
      print('Error getting field by ID: $e');
      return null;
    }
  }

  // Get fields by type
  Future<List<Map<String, dynamic>>> getFieldsByType(String type) async {
    try {
      final response = await _supabase
          .from('fields')
          .select()
          .eq('type', type)
          .order('created_at', ascending: false);

      return (response as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      print('Error getting fields by type: $e');
      return [];
    }
  }

  // Search fields
  Future<List<Map<String, dynamic>>> searchFields(String query) async {
    try {
      final response = await _supabase
          .from('fields')
          .select()
          .or('name.ilike.%$query%,description.ilike.%$query%')
          .order('created_at', ascending: false);

      return (response as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      print('Error searching fields: $e');
      return [];
    }
  }

  // Get field types
  Future<List<String>> getFieldTypes() async {
    try {
      final response =
          await _supabase.from('fields').select('type').order('type');

      final types =
          (response as List).map((e) => e['type'] as String).toSet().toList();
      return types;
    } catch (e) {
      print('Error getting field types: $e');
      return [];
    }
  }

  // Update field status
  Future<Map<String, dynamic>> updateFieldStatus(
      String id, String status) async {
    try {
      final response = await _supabase
          .from('fields')
          .update({
            'status': status,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();

      return {
        'success': true,
        'data': response,
        'message': 'Status lapangan berhasil diupdate',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal mengupdate status: $e',
      };
    }
  }

  // Get fields count
  Future<int> getFieldsCount() async {
    try {
      final response = await _supabase.from('fields').select('id');
      return (response as List).length;
    } catch (e) {
      print('Error getting fields count: $e');
      return 0;
    }
  }

  // Get available fields count
  Future<int> getAvailableFieldsCount() async {
    try {
      final response =
          await _supabase.from('fields').select('id').eq('status', 'Available');
      return (response as List).length;
    } catch (e) {
      print('Error getting available fields count: $e');
      return 0;
    }
  }
}