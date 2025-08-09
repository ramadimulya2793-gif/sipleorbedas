import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:connectivity_plus/connectivity_plus.dart';

class SupabaseAuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final Connectivity _connectivity = Connectivity();

  // Get current user
  User? get currentUser => _supabase.auth.currentUser;

  // Stream of auth changes
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // Check if user is logged in
  bool get isLoggedIn => _supabase.auth.currentUser != null;

  // Helper method untuk mengecek koneksi internet
  Future<bool> _checkInternetConnection() async {
    try {
      if (kIsWeb) {
        // Untuk web, gunakan connectivity check saja
        final connectivityResult = await _connectivity.checkConnectivity();
        return connectivityResult != ConnectivityResult.none;
      } else {
        // Untuk mobile, gunakan InternetAddress.lookup
        final result = await InternetAddress.lookup('google.com');
        return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      }
    } on SocketException catch (_) {
      return false;
    } catch (e) {
      print('Error checking internet connection: $e');
      return false;
    }
  }

  // Helper method untuk retry dengan delay
  Future<T> _retryWithDelay<T>(Future<T> Function() operation,
      {int maxRetries = 3}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        return await operation();
      } catch (e) {
        if (i == maxRetries - 1) rethrow;

        // Cek koneksi internet sebelum retry
        final hasInternet = await _checkInternetConnection();
        if (!hasInternet) {
          throw Exception(
              'Tidak ada koneksi internet. Silakan cek koneksi Anda.');
        }

        // Tunggu sebentar sebelum retry
        await Future.delayed(Duration(seconds: (i + 1) * 2));
      }
    }
    throw Exception('Gagal melakukan operasi setelah $maxRetries percobaan');
  }

  // --- FUNGSI BANTU UNTUK MENGAMBIL NAMA DARI DATABASE (UPDATED for transition) ---
  // Fungsi ini dipanggil HANYA jika sudah ada user ID yang valid dari Supabase Auth.
  Future<String?> _fetchUserNameFromDb(String userId, String userEmail) async {
    try {
      // Prioritaskan pencarian di tabel 'profiles' terlebih dahulu (idealnya semua data ada di sini)
      final profileResult = await _supabase
          .from('profiles')
          .select('name')
          .eq('id', userId) // Menggunakan ID yang cocok dengan auth.users
          .maybeSingle();

      if (profileResult != null && profileResult['name'] != null) {
        print(
            'Debug: Nama ditemukan di tabel profiles: ${profileResult['name']}');
        return profileResult['name'] as String;
      }

      // Fallback terakhir: Jika tidak ditemukan berdasarkan ID di ketiga tabel, coba cari dengan email (jika diperlukan)
      final profileResultByEmail = await _supabase
          .from('profiles')
          .select('name')
          .eq('email', userEmail)
          .maybeSingle();
      if (profileResultByEmail != null &&
          profileResultByEmail['name'] != null) {
        print(
            'Debug: Nama ditemukan di tabel profiles (via email): ${profileResultByEmail['name']}');
        return profileResultByEmail['name'] as String;
      }

      print(
          'Debug: Nama pengguna tidak ditemukan di database untuk ID: $userId, Email: $userEmail');
      return null;
    } catch (e) {
      print('Error fetching user name from DB: $e');
      return null;
    }
  }

  // Get user role (UPDATED for transition)
  Future<String?> getUserRole() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('Checking role: No user logged in.');
        return null;
      }

      print('Checking role for user ID: ${user.id}, Email: ${user.email}');

      // Prioritas 1: Cek di tabel 'profiles' (ini tujuan akhir)
      final profileResponse = await _supabase
          .from('profiles')
          .select('role') // Ambil kolom 'role'
          .eq('id', user.id)
          .maybeSingle();

      if (profileResponse != null && profileResponse['role'] != null) {
        final role = profileResponse['role'] as String;
        print('User found in profiles table. Role: $role');
        return role;
      }

      // Prioritas 2: Jika tidak di 'profiles', cek di tabel 'users' (lama)
      final userResponse = await _supabase
          .from('users')
          .select('id') // Hanya perlu ID
          .eq('id', user.id)
          .maybeSingle();

      if (userResponse != null) {
        print('User found in users table. Role: user (from old table)');
        return 'user';
      }

      // Fallback jika tidak ditemukan di ketiga tabel
      print(
          'User ID ${user.id} not found in profiles, admin, or users table. Defaulting to user role.');
      return 'user';
    } catch (e) {
      print('Error getting user role: $e');
      return 'user'; // Default jika ada error
    }
  }

  // Sign in with email and password (UPDATED for transition)
  Future<Map<String, dynamic>> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      print('Attempting to sign in with email: $email');

      // Cek koneksi internet terlebih dahulu
      final hasInternet = await _checkInternetConnection();
      if (!hasInternet) {
        return {
          'success': false,
          'message': 'Tidak ada koneksi internet. Silakan cek koneksi Anda.',
        };
      }

      // Pre-check keberadaan email dan peran dari tabel 'profiles', 'admin', atau 'users'
      // Ini penting agar kita tahu peran sebelum menyimpan ke SharedPreferences.
      String? userRole;
      bool userExistsInDB = false;

      final profileCheck = await _retryWithDelay(() async {
        return await _supabase
            .from('profiles')
            .select('id, role')
            .eq('email', email)
            .maybeSingle();
      });

      if (profileCheck != null) {
        userExistsInDB = true;
        userRole = profileCheck['role'] as String;
      } else {
        userExistsInDB = false;
        userRole = 'user'; // Default role
      }

      // Sementara disable pre-check untuk testing
      // if (!userExistsInDB) {
      //   return {'success': false, 'message': 'Email tidak terdaftar.'};
      // }

      // --- UTAMA: Autentikasi via Supabase Auth ---
      final AuthResponse response = await _retryWithDelay(() async {
        return await _supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      });

      if (response.user != null) {
        print('Login successful via Supabase Auth for ${response.user!.email}');

        // Ambil nama pengguna setelah login berhasil (menggunakan fungsi _fetchUserNameFromDb yang diperbarui)
        final userId = response.user!.id;
        final userEmail = response.user!.email ?? '';
        final userName = await _fetchUserNameFromDb(userId, userEmail);

        // Simpan ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userRole',
            userRole ?? 'user'); // Gunakan role yang ditemukan, default 'user'
        await prefs.setString('userEmail', email);
        if (userName != null) {
          await prefs.setString('userName', userName);
          print(
              'Debug: Nama pengguna disimpan di SharedPreferences: $userName');
        } else {
          await prefs.remove('userName');
          print(
              'Debug: Nama pengguna tidak ditemukan, menghapus dari SharedPreferences.');
        }

        // Setup auth state listener untuk menangani refresh token
        setupAuthStateListener();

        return {
          'success': true,
          'user': response.user,
          'role': userRole ?? 'user',
          'userName': userName,
        };
      } else {
        throw Exception(
            'Login gagal: Respon pengguna kosong dari Supabase Auth.');
      }
    } on AuthException catch (e) {
      print('AuthException during login: ${e.message}');
      String message;
      switch (e.message) {
        case 'Invalid login credentials':
          message = 'Email atau password salah';
          break;
        case 'Email not confirmed':
          message = 'Email belum dikonfirmasi. Silakan cek email Anda.';
          break;
        case 'User already registered':
          message = 'Email sudah terdaftar. Silakan login.';
          break;
        default:
          message = 'Terjadi kesalahan autentikasi: ${e.message}';
      }
      return {
        'success': false,
        'message': message,
      };
    } on SocketException catch (e) {
      print('SocketException during login: $e');
      return {
        'success': false,
        'message':
            'Gagal terhubung ke server. Silakan cek koneksi internet Anda.',
      };
    } catch (e) {
      print('General error during login: $e');
      String errorMessage = 'Terjadi kesalahan tidak terduga';

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        errorMessage =
            'Gagal terhubung ke server. Silakan cek koneksi internet Anda.';
      } else if (e.toString().contains('timeout') ||
          e.toString().contains('TimeoutException')) {
        errorMessage = 'Koneksi timeout. Silakan coba lagi.';
      } else {
        errorMessage = 'Terjadi kesalahan tidak terduga: ${e.toString()}';
      }

      return {
        'success': false,
        'message': errorMessage,
      };
    }
  }

  // Register with email and password (UPDATED for transition: Prioritize 'profiles' then old tables)
  Future<Map<String, dynamic>> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      // Periksa apakah email sudah terdaftar di semua tabel
      final existingProfile = await _supabase
          .from('profiles')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      // Cek di tabel admin jika ada (optional)
      bool emailExists = existingProfile != null;

      try {
        final existingAdmin = await _supabase
            .from('admin')
            .select('email')
            .eq('email', email)
            .maybeSingle();

        if (existingAdmin != null) {
          emailExists = true;
        }
      } catch (e) {
        // Jika tabel admin tidak ada, abaikan error
        print('Admin table not found, skipping admin check: $e');
      }

      if (emailExists) {
        return {
          'success': false,
          'message':
              'Email sudah terdaftar. Silakan login atau gunakan email lain.'
        };
      }

      print('Attempting to register with email: $email');
      // Logika Anda untuk menentukan peran (misal, berdasarkan email, atau default 'user')
      String userRole =
          email.toLowerCase().contains('admin') ? 'admin' : 'user';

      // --- UTAMA: Registrasi via Supabase Auth ---
      // Tambahkan data tambahan untuk membantu validasi
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
          'phone': phone,
          'role': userRole,
        },
        // Auto-confirm user untuk development (hapus untuk production)
        emailRedirectTo: null,
      );

      if (response.user != null) {
        print(
            'User created successfully via Supabase Auth: ${response.user!.email}');

        // --- SISIPKAN DATA PROFIL KE TABEL public.profiles ---
        // Semua registrasi baru akan masuk ke tabel 'profiles'
        await _supabase.from('profiles').insert({
          'id': response.user!.id, // Menggunakan ID dari Supabase Auth
          'name': name,
          'email': email,
          'phone': phone,
          'role': userRole, // Set peran di sini
          'is_active': true,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
        print('User profile saved to public.profiles with role: $userRole');

        // Simpan ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userRole', userRole);
        await prefs.setString('userEmail', email);
        await prefs.setString('userName', name);
        print(
            'Debug: Nama pengguna disimpan di SharedPreferences (registrasi): $name');

        return {
          'success': true,
          'user': response.user,
          'message':
              'Registrasi berhasil. Silakan cek email Anda untuk verifikasi jika diaktifkan.',
          'userName': name,
          'role': userRole, // Kembalikan peran juga
        };
      } else {
        throw Exception(
            'Registrasi gagal: Respon pengguna kosong dari Supabase Auth.');
      }
    } on AuthException catch (e) {
      print('AuthException during registration: ${e.message}');
      String message;

      // Handle specific email validation errors
      if (e.message.contains('Invalid') || e.message.contains('email')) {
        message =
            'Format email tidak valid. Pastikan email menggunakan format yang benar (contoh: user@domain.com).';
      } else if (e.message.contains('Email address') &&
          e.message.contains('is invalid')) {
        message =
            'Email tidak valid. Pastikan email menggunakan domain yang benar (contoh: gmail.com, yahoo.com).';
      } else if (e.message.contains('Email address') &&
          e.message.contains('is invalid')) {
        // Handle Supabase email validation error
        message =
            'Email tidak valid. Silakan gunakan email dengan domain yang umum (gmail.com, yahoo.com, dll).';
      } else {
        switch (e.message) {
          case 'User already registered':
            message = 'Email sudah terdaftar. Silakan login.';
            break;
          case 'Password should be at least 6 characters':
            message = 'Password minimal 6 karakter.';
            break;
          case 'Email rate limit exceeded':
            message = 'Terlalu banyak permintaan. Coba lagi nanti.';
            break;
          case 'Signup disabled':
            message = 'Registrasi sedang dinonaktifkan. Silakan hubungi admin.';
            break;
          default:
            message = 'Terjadi kesalahan registrasi: ${e.message}';
        }
      }
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      print('General error during registration: $e');
      return {
        'success': false,
        'message': 'Terjadi kesalahan tidak terduga: ${e.toString()}',
      };
    }
  }

  // Alternative registration method that bypasses strict email validation
  Future<Map<String, dynamic>> registerWithEmailAndPasswordAlternative({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      print('Attempting alternative registration with email: $email');

      // Validate email format manually
      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
        return {
          'success': false,
          'message': 'Format email tidak valid. Gunakan format: user@domain.com'
        };
      }

      // Check if email already exists
      final existingProfile = await _supabase
          .from('profiles')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      if (existingProfile != null) {
        return {
          'success': false,
          'message':
              'Email sudah terdaftar. Silakan login atau gunakan email lain.'
        };
      }

      // Determine user role
      String userRole =
          email.toLowerCase().contains('admin') ? 'admin' : 'user';

      // Try registration with minimal data
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        // Remove data field to avoid validation issues
        emailRedirectTo: null,
      );

      if (response.user != null) {
        print(
            'User created successfully via Supabase Auth: ${response.user!.email}');

        // Check if profile already exists (trigger might have created it)
        final existingProfileAfterAuth = await _supabase
            .from('profiles')
            .select('id')
            .eq('id', response.user!.id)
            .maybeSingle();

        if (existingProfileAfterAuth == null) {
          // Insert profile data only if it doesn't exist
          await _supabase.from('profiles').insert({
            'id': response.user!.id,
            'name': name,
            'email': email,
            'phone': phone,
            'role': userRole,
            'is_active': true,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          });
          print('Profile created manually');
        } else {
          print('Profile already exists (created by trigger)');
          // Update existing profile with additional data
          await _supabase.from('profiles').update({
            'name': name,
            'phone': phone,
            'role': userRole,
            'updated_at': DateTime.now().toIso8601String(),
          }).eq('id', response.user!.id);
          print('Profile updated with additional data');
        }

        // Save to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userRole', userRole);
        await prefs.setString('userEmail', email);
        await prefs.setString('userName', name);

        return {
          'success': true,
          'user': response.user,
          'message': 'Registrasi berhasil!',
          'userName': name,
          'role': userRole,
        };
      } else {
        throw Exception('Registrasi gagal: Respon pengguna kosong.');
      }
    } on AuthException catch (e) {
      print('AuthException during alternative registration: ${e.message}');

      String message;
      if (e.message.contains('Email address') &&
          e.message.contains('is invalid')) {
        message =
            'Email tidak valid. Coba gunakan email lain atau hubungi admin.';
      } else if (e.message.contains('User already registered')) {
        message = 'Email sudah terdaftar. Silakan login.';
      } else if (e.message
          .contains('Password should be at least 6 characters')) {
        message = 'Password minimal 6 karakter.';
      } else {
        message = 'Terjadi kesalahan registrasi: ${e.message}';
      }

      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      print('General error during alternative registration: $e');

      // Handle duplicate key error specifically
      if (e
          .toString()
          .contains('duplicate key value violates unique constraint')) {
        print('Duplicate key detected, trying to handle gracefully');

        // Determine user role for this case
        String userRole =
            email.toLowerCase().contains('admin') ? 'admin' : 'user';

        // Try to get the current user and complete registration
        final user = _supabase.auth.currentUser;
        if (user != null) {
          try {
            // Update existing profile
            await _supabase.from('profiles').update({
              'name': name,
              'phone': phone,
              'role': userRole,
              'updated_at': DateTime.now().toIso8601String(),
            }).eq('id', user.id);

            // Save to SharedPreferences
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', true);
            await prefs.setString('userRole', userRole);
            await prefs.setString('userEmail', email);
            await prefs.setString('userName', name);

            return {
              'success': true,
              'user': user,
              'message': 'Registrasi berhasil!',
              'userName': name,
              'role': userRole,
            };
          } catch (updateError) {
            print('Error updating profile: $updateError');
            return {
              'success': false,
              'message':
                  'Registrasi berhasil tapi ada masalah dengan profil. Silakan coba login.',
            };
          }
        }
      }

      return {
        'success': false,
        'message': 'Terjadi kesalahan tidak terduga: ${e.toString()}',
      };
    }
  }

  // Sign out (No changes needed)
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear(); // Hapus semua data termasuk 'userName'
      print('User signed out and SharedPreferences cleared.');
    } catch (e) {
      print('Error signing out: $e');
      throw Exception('Gagal logout: ${e.toString()}');
    }
  }

  // Create admin user (UPDATED for transition: Creates in 'profiles' with 'admin' role)
  // Perhatikan: Fungsi ini sebaiknya hanya dipanggil dari sisi server atau alat admin yang aman,
  // BUKAN dari aplikasi client-side Flutter biasa.
  Future<Map<String, dynamic>> createAdminUser({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      // Periksa apakah email sudah terdaftar di tabel 'profiles'
      final existingProfile = await _supabase
          .from('profiles')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      if (existingProfile != null) {
        return {
          'success': false,
          'message': 'Email sudah terdaftar di tabel profiles.'
        };
      }
      // Anda mungkin juga ingin memeriksa tabel 'admin' lama di sini jika ingin mencegah duplikasi total
      // Namun, jika tujuannya adalah memigrasi sepenuhnya ke 'profiles',
      // maka pemeriksaan ini akan menjadi redundan setelah migrasi selesai.

      // Buat user di Supabase Auth (admin akan terdaftar di auth.users)
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        // Simpan data admin ke tabel 'profiles' dengan role 'admin'
        await _supabase.from('profiles').insert({
          'id': response.user!.id,
          'name': name,
          'email': email,
          'phone': phone,
          'role': 'admin', // Set role langsung ke 'admin'
          'is_active': true,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });

        return {
          'success': true,
          'user': response.user,
          'message': 'Admin user created successfully',
        };
      } else {
        throw Exception('Failed to create admin user via Supabase Auth.');
      }
    } on AuthException catch (e) {
      return {
        'success': false,
        'message': 'Auth Error creating admin: ${e.message}',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'General error creating admin: ${e.toString()}',
      };
    }
  }

  // Check email availability
  Future<Map<String, dynamic>> checkEmailAvailability(String email) async {
    try {
      // Periksa di tabel profiles (tabel utama)
      final existingProfile = await _supabase
          .from('profiles')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      // Hanya cek di tabel yang ada untuk menghindari error
      bool isAvailable = existingProfile == null;

      // Cek di tabel admin jika ada (optional)
      try {
        final existingAdmin = await _supabase
            .from('admin')
            .select('email')
            .eq('email', email)
            .maybeSingle();

        if (existingAdmin != null) {
          isAvailable = false;
        }
      } catch (e) {
        // Jika tabel admin tidak ada, abaikan error
        print('Admin table not found, skipping admin check: $e');
      }

      return {
        'available': isAvailable,
        'message': isAvailable ? 'Email tersedia' : 'Email sudah terdaftar'
      };
    } catch (e) {
      print('Error checking email availability: $e');
      return {
        'available': true, // Default ke true jika error
        'message': 'Tidak dapat memverifikasi email'
      };
    }
  }

  // Helper function untuk mendapatkan halaman yang tepat berdasarkan role
  Future<String> getTargetPageForUser() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('No user logged in, returning /login');
        return '/login';
      }

      final userRole = await getUserRole();
      print('User role: $userRole');

      if (userRole == 'admin') {
        print('User is admin, returning /admin-dashboard');
        return '/admin-dashboard';
      } else {
        print('User is regular user, returning /home');
        return '/home';
      }
    } catch (e) {
      print('Error getting target page: $e');
      return '/login';
    }
  }

  // Function untuk memastikan user profile ada
  Future<void> ensureUserProfile() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('No user logged in, cannot ensure profile');
        return;
      }

      // Cek apakah profile sudah ada
      print('🔍 Checking profile for user ID: ${user.id}');
      final existingProfile = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();

      if (existingProfile == null) {
        print(
            'Profile not found, creating new profile for user: ${user.email}');

        // Buat profile baru
        await _supabase.from('profiles').insert({
          'id': user.id,
          'name':
              user.userMetadata?['name'] ?? user.email?.split('@')[0] ?? 'User',
          'email': user.email,
          'role': user.email?.toLowerCase().contains('admin') == true
              ? 'admin'
              : 'user',
          'is_active': true,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });

        print('Profile created successfully for user: ${user.email}');
      } else {
        print('Profile already exists for user: ${user.email}');
      }
    } catch (e) {
      print('Error ensuring user profile: $e');
    }
  }

  // Handle refresh token dengan retry mechanism
  Future<void> handleRefreshToken() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('No user to refresh token for');
        return;
      }

      // Cek koneksi internet terlebih dahulu
      final hasInternet = await _checkInternetConnection();
      if (!hasInternet) {
        print('No internet connection for token refresh');
        return;
      }

      // Coba refresh token dengan retry
      await _retryWithDelay(() async {
        await _supabase.auth.refreshSession();
        print('Token refreshed successfully');
      }, maxRetries: 2);
    } catch (e) {
      print('Error refreshing token: $e');
      // Jangan throw error untuk refresh token, karena user masih bisa menggunakan app
    }
  }

  // Setup auth state listener dengan error handling
  void setupAuthStateListener() {
    _supabase.auth.onAuthStateChange.listen((data) {
      print('Auth state changed: ${data.event}');

      if (data.event == AuthChangeEvent.tokenRefreshed) {
        print('Token refreshed successfully');
      } else if (data.event == AuthChangeEvent.signedIn) {
        print('User signed in: ${data.session?.user.email}');
      } else if (data.event == AuthChangeEvent.signedOut) {
        print('User signed out');
      }
    });
  }

  // Reset password (Perbaikan error 'e.message' dan penanganan error umum)
  Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
      return {
        'success': true,
        'message':
            'Link reset password telah dikirim ke email Anda. Cek kotak masuk!',
      };
    } on AuthException catch (e) {
      return {
        'success': false,
        'message': 'Terjadi kesalahan saat mereset password: ${e.message}',
      };
    } catch (e) {
      print('General error during password reset: $e');
      return {
        'success': false,
        'message':
            'Terjadi kesalahan tidak terduga saat mereset password: ${e.toString()}',
      };
    }
  }

  // Sync user from Supabase Auth to admin table (DEPRECATED for 'profiles' approach)
  // Fungsi ini sudah tidak relevan lagi jika semua data profil dan peran ada di 'profiles'.
  // Saya akan mengosongkan isinya dan memberikan pesan peringatan.
  // Anda bisa menghapus fungsi ini sepenuhnya setelah migrasi selesai dan tidak lagi membutuhkannya.
  Future<Map<String, dynamic>> syncUserToAdmin(String email) async {
    print(
        'Warning: syncUserToAdmin function is deprecated and now a no-op. All profile management should happen via the `profiles` table.');
    return {
      'success': false,
      'message':
          'Fungsi ini sudah usang dan tidak melakukan operasi apa pun. Manajemen profil sekarang dilakukan melalui tabel `profiles`.',
    };
  }

  // Get current user profile data
  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('No user logged in');
        return null;
      }

      // Get user profile from database
      final profileResult = await _supabase
          .from('profiles')
          .select('*')
          .eq('id', user.id)
          .maybeSingle();

      if (profileResult != null) {
        return {
          'id': profileResult['id'],
          'name': profileResult['name'] ??
              user.userMetadata?['name'] ??
              user.email?.split('@')[0] ??
              'User',
          'email': profileResult['email'] ?? user.email,
          'phone': profileResult['phone'] ??
              '+62812345678', // Default phone if not set
          'role': profileResult['role'] ?? 'user',
        };
      }

      // Fallback to user metadata if profile not found
      return {
        'id': user.id,
        'name':
            user.userMetadata?['name'] ?? user.email?.split('@')[0] ?? 'User',
        'email': user.email,
        'phone': '+62812345678', // Default phone
        'role': 'user',
      };
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }
}
