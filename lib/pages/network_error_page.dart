import 'package:flutter/material.dart';
import '../services/network_service.dart';

class NetworkErrorPage extends StatefulWidget {
  final String? errorMessage;
  final VoidCallback? onRetry;

  const NetworkErrorPage({
    super.key,
    this.errorMessage,
    this.onRetry,
  });

  @override
  State<NetworkErrorPage> createState() => _NetworkErrorPageState();
}

class _NetworkErrorPageState extends State<NetworkErrorPage> {
  final NetworkService _networkService = NetworkService();
  bool _isCheckingConnection = false;
  String _connectionStatus = 'Memeriksa koneksi...';

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    setState(() {
      _isCheckingConnection = true;
      _connectionStatus = 'Memeriksa koneksi internet...';
    });

    try {
      // Cek koneksi internet
      final hasInternet = await _networkService.checkInternetConnection();

      if (hasInternet) {
        setState(() {
          _connectionStatus = 'Koneksi internet tersedia';
        });

        // Cek koneksi ke Supabase
        final hasSupabase = await _networkService.checkSupabaseConnection();

        if (hasSupabase) {
          setState(() {
            _connectionStatus = 'Koneksi ke server berhasil';
          });

          // Tunggu sebentar lalu kembali ke halaman sebelumnya
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.of(context).pop();
          }
        } else {
          setState(() {
            _connectionStatus = 'Tidak dapat terhubung ke server';
          });
        }
      } else {
        setState(() {
          _connectionStatus = 'Tidak ada koneksi internet';
        });
      }
    } catch (e) {
      setState(() {
        _connectionStatus = 'Error: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isCheckingConnection = false;
      });
    }
  }

  Future<void> _retryConnection() async {
    await _checkConnection();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Masalah Koneksi'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon berdasarkan status koneksi
              Icon(
                _isCheckingConnection
                    ? Icons.wifi_find
                    : _connectionStatus.contains('berhasil')
                        ? Icons.wifi
                        : Icons.wifi_off,
                size: 80,
                color: _isCheckingConnection
                    ? Colors.blue
                    : _connectionStatus.contains('berhasil')
                        ? Colors.green
                        : Colors.orange,
              ),
              const SizedBox(height: 24),

              // Status koneksi
              Text(
                _connectionStatus,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Pesan error jika ada
              if (widget.errorMessage != null) ...[
                Text(
                  widget.errorMessage!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
              ],

              // Loading indicator jika sedang cek koneksi
              if (_isCheckingConnection) ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                const Text(
                  'Mohon tunggu...',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                ),
              ] else ...[
                // Tombol retry
                ElevatedButton.icon(
                  onPressed: _retryConnection,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Tombol kembali ke login
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacementNamed('/login');
                  },
                  child: const Text(
                    'Kembali ke Login',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // Tips koneksi
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'Tips Koneksi',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• Pastikan perangkat terhubung ke internet\n'
                      '• Coba matikan dan nyalakan WiFi/mobile data\n'
                      '• Pastikan sinyal internet stabil\n'
                      '• Coba restart aplikasi jika masalah berlanjut',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
