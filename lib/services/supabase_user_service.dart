import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseUserService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get user profile from profiles table
  Future<Map<String, dynamic>> getUserProfile(String userId) async {
    try {
      print('🔍 Getting user profile for user ID: $userId');

      // Validate user ID
      if (userId.isEmpty) {
        print('❌ Error: User ID is empty');
        return {};
      }

      // Check authentication
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        print('❌ Error: No authenticated user');
        return {};
      }

      print('🔐 Current authenticated user: ${currentUser.id}');

      final response = await _supabase
          .from('profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

      print('📋 Database response: $response');

      if (response != null) {
        print('✅ User profile found: $response');
        return Map<String, dynamic>.from(response);
      } else {
        print('⚠️ User profile not found, creating default profile');
        // Create default profile if not exists
        return await _createDefaultProfile(userId);
      }
    } catch (e) {
      print('❌ Error getting user profile: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: $e');
      return {};
    }
  }

  // Create default profile for user
  Future<Map<String, dynamic>> _createDefaultProfile(String userId) async {
    try {
      print('📝 Creating default profile for user ID: $userId');

      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('❌ Error: No authenticated user for creating default profile');
        return {};
      }

      final defaultProfile = {
        'id': userId,
        'name': user.email?.split('@')[0] ?? 'User',
        'email': user.email ?? '',
        'phone': '',
        'address': '',
        'avatar_url': null,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      print('📋 Default profile data: $defaultProfile');

      final response =
          await _supabase.from('profiles').insert(defaultProfile).select();

      print('✅ Default profile created successfully: $response');
      return defaultProfile;
    } catch (e) {
      print('❌ Error creating default profile: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: $e');
      return {};
    }
  }

  // Update user profile
  Future<bool> updateUserProfile(
      String userId, Map<String, dynamic> updates) async {
    try {
      print('📝 Updating user profile for user ID: $userId');
      print('📊 Updates: $updates');

      // Validate user ID
      if (userId.isEmpty) {
        print('❌ Error: User ID is empty');
        return false;
      }

      // Validate updates
      if (updates.isEmpty) {
        print('❌ Error: No updates provided');
        return false;
      }

      // Check authentication
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) {
        print('❌ Error: No authenticated user');
        return false;
      }

      print('🔐 Current authenticated user: ${currentUser.id}');
      print('🎯 Target user ID: $userId');

      // First check if profile exists
      print('🔍 Checking if profile exists...');
      final existingProfile = await _supabase
          .from('profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

      print('📋 Existing profile: $existingProfile');

      if (existingProfile == null) {
        print('⚠️ Profile not found, creating new profile');

        // Create new profile if doesn't exist
        final newProfile = {
          'id': userId,
          ...updates,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };

        print('📝 Creating new profile: $newProfile');

        final insertResponse =
            await _supabase.from('profiles').insert(newProfile).select();

        print('✅ New profile created successfully: $insertResponse');
        return true;
      }

      // Update existing profile
      print('📝 Updating existing profile...');

      final updateData = {
        ...updates,
        'updated_at': DateTime.now().toIso8601String(),
      };

      print('📊 Update data: $updateData');

      final response = await _supabase
          .from('profiles')
          .update(updateData)
          .eq('id', userId)
          .select();

      print('✅ User profile updated successfully: $response');
      return true;
    } catch (e) {
      print('❌ Error updating user profile: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: $e');
      return false;
    }
  }

  // Delete user profile
  Future<bool> deleteUserProfile(String userId) async {
    try {
      print('🗑️ Deleting user profile for user ID: $userId');

      await _supabase.from('profiles').delete().eq('id', userId);

      print('✅ User profile deleted successfully');
      return true;
    } catch (e) {
      print('❌ Error deleting user profile: $e');
      return false;
    }
  }

  // Get all users (admin only)
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      print('🔍 Getting all users');

      final response = await _supabase
          .from('profiles')
          .select('*')
          .order('created_at', ascending: false);

      final users = (response as List).map((user) {
        return Map<String, dynamic>.from(user);
      }).toList();

      print('✅ Found ${users.length} users');
      return users;
    } catch (e) {
      print('❌ Error getting all users: $e');
      return [];
    }
  }

  // Search users by name or email
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      print('🔍 Searching users with query: $query');

      final response = await _supabase
          .from('profiles')
          .select('*')
          .or('name.ilike.%$query%,email.ilike.%$query%')
          .order('name');

      final users = (response as List).map((user) {
        return Map<String, dynamic>.from(user);
      }).toList();

      print('✅ Found ${users.length} users matching query');
      return users;
    } catch (e) {
      print('❌ Error searching users: $e');
      return [];
    }
  }

  // Get user by ID
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      print('🔍 Getting user by ID: $userId');

      final response = await _supabase
          .from('profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

      if (response != null) {
        print('✅ User found: $response');
        return Map<String, dynamic>.from(response);
      } else {
        print('❌ User not found');
        return null;
      }
    } catch (e) {
      print('❌ Error getting user by ID: $e');
      return null;
    }
  }

  // Update user role (admin only)
  Future<bool> updateUserRole(String userId, String role) async {
    try {
      print('📝 Updating user role for user ID: $userId to role: $role');

      final response = await _supabase
          .from('profiles')
          .update({
            'role': role,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId)
          .select();

      print('✅ User role updated successfully: $response');
      return true;
    } catch (e) {
      print('❌ Error updating user role: $e');
      return false;
    }
  }

  // Get user statistics
  Future<Map<String, dynamic>> getUserStatistics() async {
    try {
      print('📊 Getting user statistics');

      final totalUsersResponse = await _supabase.from('profiles').select('id');

      final activeUsersResponse = await _supabase
          .from('profiles')
          .select('id')
          .gte(
              'last_sign_in_at',
              DateTime.now()
                  .subtract(const Duration(days: 30))
                  .toIso8601String());

      final newUsersResponse = await _supabase
          .from('profiles')
          .select('id')
          .gte(
              'created_at',
              DateTime.now()
                  .subtract(const Duration(days: 7))
                  .toIso8601String());

      final statistics = {
        'totalUsers': (totalUsersResponse as List).length,
        'activeUsers': (activeUsersResponse as List).length,
        'newUsers': (newUsersResponse as List).length,
      };

      print('✅ User statistics: $statistics');
      return statistics;
    } catch (e) {
      print('❌ Error getting user statistics: $e');
      return {
        'totalUsers': 0,
        'activeUsers': 0,
        'newUsers': 0,
      };
    }
  }

  // Update user status (for admin)
  Future<Map<String, dynamic>> updateUserStatus(
      String userId, String newStatus, String table) async {
    try {
      print(
          '📝 Updating user status for user ID: $userId to status: $newStatus');

      // Check current user authentication
      final currentUser = _supabase.auth.currentUser;
      print('🔐 Current authenticated user: ${currentUser?.id}');
      print('🔐 Current user email: ${currentUser?.email}');

      // Convert string status to boolean
      bool isActive = newStatus == 'true';
      print('🔄 Converting status: "$newStatus" -> $isActive (boolean)');

      // Always use 'profiles' table since that's where user data is stored
      print('🗄️ Updating profiles table with is_active: $isActive');

      // First, let's check if the user exists
      final existingUser = await _supabase
          .from('profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

      print('🔍 Existing user data: $existingUser');

      final updateResult = await _supabase
          .from('profiles')
          .update({'is_active': isActive})
          .eq('id', userId)
          .select();

      print('📊 Update result: $updateResult');

      print('✅ User status updated successfully');
      return {
        'success': true,
        'message': 'Status user berhasil diperbarui',
      };
    } catch (e) {
      print('❌ Error updating user status: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: $e');
      return {
        'success': false,
        'message': 'Terjadi kesalahan: $e',
      };
    }
  }

  // Delete user (for admin)
  Future<Map<String, dynamic>> deleteUser(String userId, String table) async {
    try {
      print('🗑️ Deleting user with ID: $userId from table: $table');

      // Check current user authentication
      final currentUser = _supabase.auth.currentUser;
      print('🔐 Current authenticated user: ${currentUser?.id}');
      print('🔐 Current user email: ${currentUser?.email}');

      // First, let's check if the user exists
      final existingUser = await _supabase
          .from('profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

      print('🔍 Existing user data: $existingUser');

      // Always use 'profiles' table since that's where user data is stored
      print('🗄️ Deleting from profiles table');

      final deleteResult =
          await _supabase.from('profiles').delete().eq('id', userId).select();

      print('📊 Delete result: $deleteResult');

      print('✅ User deleted successfully');
      return {
        'success': true,
        'message': 'User berhasil dihapus',
      };
    } catch (e) {
      print('❌ Error deleting user: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Error details: $e');
      return {
        'success': false,
        'message': 'Terjadi kesalahan: $e',
      };
    }
  }

  // Get user details (for admin)
  Future<Map<String, dynamic>?> getUserDetails(
      String userId, String table) async {
    try {
      print('🔍 Getting user details for user ID: $userId from table: $table');

      final response = await _supabase
          .from(table)
          .select('*')
          .eq('id', userId)
          .maybeSingle();

      if (response != null) {
        print('✅ User details found: $response');
        return Map<String, dynamic>.from(response);
      } else {
        print('❌ User details not found');
        return null;
      }
    } catch (e) {
      print('❌ Error getting user details: $e');
      return null;
    }
  }

  // Get users count (for admin)
  Future<Map<String, int>> getUsersCount() async {
    try {
      print('📊 Getting users count');

      final response = await _supabase.from('profiles').select('id');
      final count = (response as List).length;

      print('✅ Users count: $count');
      return {
        'users': count,
        'total': count,
      };
    } catch (e) {
      print('❌ Error getting users count: $e');
      return {'users': 0, 'total': 0};
    }
  }
}
