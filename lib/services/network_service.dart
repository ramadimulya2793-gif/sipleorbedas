import 'dart:io';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class NetworkService {
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  final Connectivity _connectivity = Connectivity();
  bool _isConnected = true;
  bool _isSupabaseConnected = true;

  // Stream untuk mendengarkan perubahan koneksi
  Stream<bool> get connectionStream => _connectivity.onConnectivityChanged
      .map((result) => result != ConnectivityResult.none);

  // Cek koneksi internet
  Future<bool> checkInternetConnection() async {
    try {
      if (kIsWeb) {
        // Untuk web, gunakan connectivity check saja
        final connectivityResult = await _connectivity.checkConnectivity();
        _isConnected = connectivityResult != ConnectivityResult.none;
        return _isConnected;
      } else {
        // Untuk mobile, gunakan InternetAddress.lookup
        final result = await InternetAddress.lookup('google.com');
        _isConnected = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
        return _isConnected;
      }
    } on SocketException catch (_) {
      _isConnected = false;
      return false;
    } catch (e) {
      print('Error checking internet connection: $e');
      _isConnected = false;
      return false;
    }
  }

  // Cek koneksi ke Supabase
  Future<bool> checkSupabaseConnection(
      {Duration timeout = const Duration(seconds: 10)}) async {
    try {
      final supabase = Supabase.instance.client;

      // Coba query sederhana dengan timeout
      await supabase.from('profiles').select('count').limit(1).timeout(timeout);

      _isSupabaseConnected = true;
      return true;
    } catch (e) {
      print('Supabase connection check failed: $e');
      _isSupabaseConnected = false;
      return false;
    }
  }

  // Cek koneksi WiFi
  Future<bool> isWifiConnected() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult == ConnectivityResult.wifi;
    } catch (e) {
      print('Error checking WiFi connection: $e');
      return false;
    }
  }

  // Cek koneksi mobile data
  Future<bool> isMobileDataConnected() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult == ConnectivityResult.mobile;
    } catch (e) {
      print('Error checking mobile data connection: $e');
      return false;
    }
  }

  // Cek apakah ada koneksi apapun
  Future<bool> hasAnyConnection() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult != ConnectivityResult.none;
    } catch (e) {
      print('Error checking any connection: $e');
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
    } else if (error.toString().contains('NetworkException')) {
      return 'Masalah jaringan. Silakan cek koneksi internet Anda.';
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
        error.toString().contains('AuthRetryableFetchException') ||
        error.toString().contains('NetworkException');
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

  // Get current connection status
  bool get isConnected => _isConnected;
  bool get isSupabaseConnected => _isSupabaseConnected;

  // Show network error dialog
  static void showNetworkErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.wifi_off, color: Colors.orange),
              SizedBox(width: 8),
              Text('Masalah Koneksi'),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Retry connection
                NetworkService().checkInternetConnection();
              },
              child: const Text('Coba Lagi'),
            ),
          ],
        );
      },
    );
  }

  // Show network status snackbar
  static void showNetworkStatusSnackBar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error : Icons.check_circle,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
        action: isError
            ? SnackBarAction(
                label: 'Coba Lagi',
                textColor: Colors.white,
                onPressed: () {
                  NetworkService().checkInternetConnection();
                },
              )
            : null,
      ),
    );
  }
}
