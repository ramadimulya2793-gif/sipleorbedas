import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectionService {
  static final ConnectionService _instance = ConnectionService._internal();
  factory ConnectionService() => _instance;
  ConnectionService._internal();

  final Connectivity _connectivity = Connectivity();

  // Cek koneksi internet
  Future<bool> checkInternetConnection() async {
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

  // Cek koneksi ke Supabase dengan timeout
  Future<bool> checkSupabaseConnection(
      {Duration timeout = const Duration(seconds: 10)}) async {
    try {
      final supabase = Supabase.instance.client;

      // Coba query sederhana dengan timeout
      await supabase.from('profiles').select('count').limit(1).timeout(timeout);

      return true;
    } catch (e) {
      print('Supabase connection check failed: $e');
      return false;
    }
  }

  // Test koneksi ke hostname Supabase
  Future<bool> testHostnameResolution() async {
    try {
      if (kIsWeb) {
        // Untuk web, skip hostname resolution test
        return true;
      } else {
        // Untuk mobile, test hostname resolution
        final result =
            await InternetAddress.lookup('zoflhjahrlhguairqjes.supabase.co');
        return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      }
    } on SocketException catch (e) {
      print('Hostname resolution failed: $e');
      return false;
    } catch (e) {
      print('Error testing hostname resolution: $e');
      return false;
    }
  }

  // Retry mechanism dengan exponential backoff
  Future<T> retryWithBackoff<T>(
    Future<T> Function() operation, {
    int maxRetries = 3,
    Duration initialDelay = const Duration(seconds: 1),
  }) async {
    Duration delay = initialDelay;

    for (int i = 0; i < maxRetries; i++) {
      try {
        return await operation();
      } catch (e) {
        if (i == maxRetries - 1) rethrow;

        // Cek koneksi internet sebelum retry
        final hasInternet = await checkInternetConnection();
        if (!hasInternet) {
          throw Exception(
              'Tidak ada koneksi internet. Silakan cek koneksi Anda.');
        }

        // Tunggu dengan exponential backoff
        await Future.delayed(delay);
        delay = Duration(seconds: delay.inSeconds * 2);
      }
    }

    throw Exception('Gagal melakukan operasi setelah $maxRetries percobaan');
  }

  // Handle refresh token dengan error handling
  Future<void> handleTokenRefresh() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        print('No user to refresh token for');
        return;
      }

      // Cek koneksi internet terlebih dahulu
      final hasInternet = await checkInternetConnection();
      if (!hasInternet) {
        print('No internet connection for token refresh');
        return;
      }

      // Coba refresh token dengan retry
      await retryWithBackoff(() async {
        await supabase.auth.refreshSession();
        print('Token refreshed successfully');
      }, maxRetries: 2);
    } catch (e) {
      print('Error refreshing token: $e');
      // Jangan throw error untuk refresh token, karena user masih bisa menggunakan app
    }
  }

  // Format error message untuk user
  String formatErrorMessage(dynamic error) {
    if (error.toString().contains('SocketException') ||
        error.toString().contains('Failed host lookup')) {
      return 'Gagal terhubung ke server. Silakan cek koneksi internet Anda.';
    } else if (error.toString().contains('timeout') ||
        error.toString().contains('TimeoutException')) {
      return 'Koneksi timeout. Silakan coba lagi.';
    } else if (error.toString().contains('AuthException')) {
      return 'Terjadi kesalahan autentikasi. Silakan coba lagi.';
    } else if (error.toString().contains('AuthRetryableFetchException')) {
      return 'Masalah koneksi saat memperbarui sesi. Silakan coba lagi.';
    } else {
      return 'Terjadi kesalahan tidak terduga. Silakan coba lagi.';
    }
  }

  // Cek apakah error adalah network error
  bool isNetworkError(dynamic error) {
    return error.toString().contains('SocketException') ||
        error.toString().contains('Failed host lookup') ||
        error.toString().contains('timeout') ||
        error.toString().contains('TimeoutException') ||
        error.toString().contains('Connection refused') ||
        error.toString().contains('AuthRetryableFetchException');
  }

  // Setup periodic connection check
  void setupPeriodicConnectionCheck() {
    // Cek koneksi setiap 30 detik
    Future.delayed(const Duration(seconds: 30), () async {
      final hasInternet = await checkInternetConnection();
      if (!hasInternet) {
        print('Warning: No internet connection detected');
      }

      // Schedule next check
      setupPeriodicConnectionCheck();
    });
  }
}
