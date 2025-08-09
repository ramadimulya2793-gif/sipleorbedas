import 'dart:async';

class TempFieldService {
  // Temporary field service without Supabase

  final StreamController<List<Map<String, dynamic>>> _fieldsController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  final List<Map<String, dynamic>> _fields = [
    {
      'id': '1',
      'name': 'Lapangan Futsal A',
      'type': 'Futsal',
      'price': 150000.0,
      'description': 'Lapangan futsal indoor dengan rumput sintetis',
      'image_url': 'assets/images/gdindoor.jpg',
      'status': 'Available',
      'created_at': DateTime.now().toIso8601String(),
    },
    {
      'id': '2',
      'name': 'Lapangan Basket B',
      'type': 'Basket',
      'price': 100000.0,
      'description': 'Lapangan basket outdoor dengan permukaan beton',
      'image_url': 'assets/images/ndx.jpg',
      'status': 'Available',
      'created_at': DateTime.now().toIso8601String(),
    },
  ];

  // Get all fields stream
  Stream<List<Map<String, dynamic>>> getFieldsStream() {
    // Send initial data
    _fieldsController.add(_fields);
    return _fieldsController.stream;
  }

  // Get available fields stream
  Stream<List<Map<String, dynamic>>> getAvailableFieldsStream() {
    final availableFields =
        _fields.where((field) => field['status'] == 'Available').toList();
    return Stream.value(availableFields);
  }

  // Add new field
  Future<Map<String, dynamic>> addField({
    required String name,
    required String type,
    required double price,
    required String description,
    String? imageUrl,
    String status = 'Available',
  }) async {
    try {
      final newField = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'type': type,
        'price': price,
        'description': description,
        'image_url': imageUrl,
        'status': status,
        'created_at': DateTime.now().toIso8601String(),
      };

      _fields.add(newField);

      // Notify listeners about the change
      _fieldsController.add(_fields);

      return {
        'success': true,
        'data': newField,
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
    required String status,
    String? imageUrl,
  }) async {
    try {
      final fieldIndex = _fields.indexWhere((field) => field['id'] == id);
      if (fieldIndex == -1) {
        return {
          'success': false,
          'message': 'Lapangan tidak ditemukan',
        };
      }

      _fields[fieldIndex] = {
        ..._fields[fieldIndex],
        'name': name,
        'type': type,
        'price': price,
        'status': status,
        'image_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      };

      // Notify listeners about the change
      _fieldsController.add(_fields);

      return {
        'success': true,
        'message': 'Lapangan berhasil diupdate',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal mengupdate lapangan: $e',
      };
    }
  }

  // Delete field
  Future<Map<String, dynamic>> deleteField(String id) async {
    try {
      _fields.removeWhere((field) => field['id'] == id);

      // Notify listeners about the change
      _fieldsController.add(_fields);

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

  // Get fields count
  Future<int> getFieldsCount() async {
    return _fields.length;
  }

  // Get available fields count
  Future<int> getAvailableFieldsCount() async {
    return _fields.where((field) => field['status'] == 'Available').length;
  }
}
