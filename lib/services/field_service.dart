import 'package:flutter/foundation.dart';

class FieldService extends ChangeNotifier {
  static final FieldService _instance = FieldService._internal();
  factory FieldService() => _instance;
  FieldService._internal();

  final List<Map<String, dynamic>> _fields = [
    // Data kosong untuk testing - lapangan akan ditambahkan dari admin dashboard
  ];

  List<Map<String, dynamic>> get fields => List.unmodifiable(_fields);

  List<Map<String, dynamic>> get availableFields =>
      _fields.where((field) => field['status'] == 'Available').toList();

  void addField(Map<String, dynamic> field) {
    _fields.add(field);
    notifyListeners();
  }

  void updateField(String id, Map<String, dynamic> updatedField) {
    final index = _fields.indexWhere((field) => field['id'] == id);
    if (index != -1) {
      _fields[index] = updatedField;
      notifyListeners();
    }
  }

  void deleteField(String id) {
    _fields.removeWhere((field) => field['id'] == id);
    notifyListeners();
  }

  Map<String, dynamic>? getFieldById(String id) {
    try {
      return _fields.firstWhere((field) => field['id'] == id);
    } catch (e) {
      return null;
    }
  }

  List<Map<String, dynamic>> getFieldsByType(String type) {
    return _fields.where((field) => field['type'] == type).toList();
  }

  List<String> get availableFieldTypes {
    return _fields.map((field) => field['type'] as String).toSet().toList();
  }
}
