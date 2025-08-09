import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class UserService {
  static const String _usersKey = 'users';

  // Get all users
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson != null) {
      final List<dynamic> usersList = json.decode(usersJson);
      return usersList.cast<Map<String, dynamic>>();
    }
    return [];
  }

  // Add new user
  Future<Map<String, dynamic>> addUser({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allUsers = await getAllUsers();

      // Check if user already exists
      final existingUser =
          allUsers.where((user) => user['email'] == email).toList();
      if (existingUser.isNotEmpty) {
        return {
          'success': false,
          'message': 'Email sudah terdaftar',
        };
      }

      final newUser = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'email': email,
        'phone': phone,
        'password': password, // In production, this should be hashed
        'role': 'user',
        'status': 'active',
        'createdAt': DateTime.now().toIso8601String(),
      };

      allUsers.add(newUser);
      await prefs.setString(_usersKey, json.encode(allUsers));

      return {
        'success': true,
        'message': 'User berhasil ditambahkan',
        'user': newUser,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal menambahkan user: $e',
      };
    }
  }

  // Update user status
  Future<Map<String, dynamic>> updateUserStatus(
      String userId, String newStatus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allUsers = await getAllUsers();

      final userIndex = allUsers.indexWhere((user) => user['id'] == userId);
      if (userIndex == -1) {
        return {
          'success': false,
          'message': 'User tidak ditemukan',
        };
      }

      allUsers[userIndex]['status'] = newStatus;
      await prefs.setString(_usersKey, json.encode(allUsers));

      return {
        'success': true,
        'message': 'Status user berhasil diupdate',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal update status user: $e',
      };
    }
  }

  // Delete user
  Future<Map<String, dynamic>> deleteUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allUsers = await getAllUsers();

      final userIndex = allUsers.indexWhere((user) => user['id'] == userId);
      if (userIndex == -1) {
        return {
          'success': false,
          'message': 'User tidak ditemukan',
        };
      }

      allUsers.removeAt(userIndex);
      await prefs.setString(_usersKey, json.encode(allUsers));

      return {
        'success': true,
        'message': 'User berhasil dihapus',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal menghapus user: $e',
      };
    }
  }

  // Get user statistics
  Future<Map<String, dynamic>> getUserStatistics() async {
    final allUsers = await getAllUsers();
    final activeUsers =
        allUsers.where((user) => user['status'] == 'active').toList();
    final inactiveUsers =
        allUsers.where((user) => user['status'] == 'inactive').toList();

    return {
      'totalUsers': allUsers.length,
      'activeUsers': activeUsers.length,
      'inactiveUsers': inactiveUsers.length,
    };
  }

  // Get recent users (last 5)
  Future<List<Map<String, dynamic>>> getRecentUsers({int limit = 5}) async {
    final allUsers = await getAllUsers();
    allUsers.sort((a, b) => DateTime.parse(b['createdAt'])
        .compareTo(DateTime.parse(a['createdAt'])));
    return allUsers.take(limit).toList();
  }

  // Clear all users (for testing)
  Future<void> clearAllUsers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_usersKey);
  }
}
