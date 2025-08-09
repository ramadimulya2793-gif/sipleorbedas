import 'package:shared_preferences/shared_preferences.dart';
import 'user_service.dart';

class TempAuthService {
  // Temporary authentication service without Supabase

  // Get current user
  Future<String?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userEmail');
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isLoggedIn') ?? false;
  }

  // Get user role
  Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userRole') ?? 'user';
  }

  // Sign in with email and password
  Future<Map<String, dynamic>> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Check for hardcoded admin user
      if (email == 'admin@sipelor.com' && password == 'admin123') {
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userRole', 'admin');
        await prefs.setString('userEmail', email);

        return {
          'success': true,
          'user': {'email': email},
          'role': 'admin',
        };
      }

      // Check for registered users
      final registeredEmail = prefs.getString('userEmail');
      final registeredPassword = prefs
          .getString('userPassword'); // We'll store this during registration

      if (registeredEmail == email && registeredPassword == password) {
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userRole', 'user');
        await prefs.setString('userEmail', email);

        return {
          'success': true,
          'user': {'email': email},
          'role': 'user',
        };
      }

      return {
        'success': false,
        'message': 'Email atau password salah',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Terjadi kesalahan: $e',
      };
    }
  }

  // Register with email and password
  Future<Map<String, dynamic>> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      // Add user to UserService
      final userService = UserService();
      final result = await userService.addUser(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );

      if (result['success']) {
        // Set current user session
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userRole', 'user');
        await prefs.setString('userEmail', email);
        await prefs.setString('userPassword', password);
        await prefs.setString('userName', name);
        await prefs.setString('userPhone', phone);

        return {
          'success': true,
          'user': {'email': email},
          'message': 'Registrasi berhasil',
        };
      } else {
        return result;
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Terjadi kesalahan: $e',
      };
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (e) {
      print('Error signing out: $e');
    }
  }
}
