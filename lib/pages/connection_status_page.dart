import 'package:flutter/material.dart';
import '../services/connection_service.dart';

class ConnectionStatusPage extends StatefulWidget {
  const ConnectionStatusPage({super.key});

  @override
  State<ConnectionStatusPage> createState() => _ConnectionStatusPageState();
}

class _ConnectionStatusPageState extends State<ConnectionStatusPage> {
  final ConnectionService _connectionService = ConnectionService();
  bool _isLoading = false;
  bool _internetConnected = false;
  bool _supabaseConnected = false;
  bool _hostnameResolved = false;
  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    _checkConnectionStatus();
  }

  Future<void> _checkConnectionStatus() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Memeriksa status koneksi...';
    });

    try {
      // Test internet connection
      final internetStatus = await _connectionService.checkInternetConnection();
      setState(() {
        _internetConnected = internetStatus;
      });

      if (internetStatus) {
        // Test hostname resolution
        final hostnameStatus =
            await _connectionService.testHostnameResolution();
        setState(() {
          _hostnameResolved = hostnameStatus;
        });

        if (hostnameStatus) {
          // Test Supabase connection
          final supabaseStatus =
              await _connectionService.checkSupabaseConnection();
          setState(() {
            _supabaseConnected = supabaseStatus;
          });

          if (supabaseStatus) {
            setState(() {
              _statusMessage = 'Semua koneksi berfungsi dengan baik!';
            });
          } else {
            setState(() {
              _statusMessage =
                  'Koneksi internet OK, tetapi gagal terhubung ke Supabase.';
            });
          }
        } else {
          setState(() {
            _statusMessage =
                'Koneksi internet OK, tetapi gagal resolve hostname Supabase.';
          });
        }
      } else {
        setState(() {
          _statusMessage =
              'Tidak ada koneksi internet. Silakan cek koneksi Anda.';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error saat memeriksa koneksi: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Koneksi'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Message
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isLoading
                    ? Colors.blue[50]
                    : (_internetConnected && _supabaseConnected
                        ? Colors.green[50]
                        : Colors.red[50]),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isLoading
                      ? Colors.blue
                      : (_internetConnected && _supabaseConnected
                          ? Colors.green
                          : Colors.red),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _isLoading
                            ? Icons.hourglass_empty
                            : (_internetConnected && _supabaseConnected
                                ? Icons.check_circle
                                : Icons.error),
                        color: _isLoading
                            ? Colors.blue
                            : (_internetConnected && _supabaseConnected
                                ? Colors.green
                                : Colors.red),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isLoading ? 'Memeriksa...' : _statusMessage,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Connection Status Cards
            _buildStatusCard(
              title: 'Koneksi Internet',
              status: _internetConnected,
              icon: Icons.wifi,
              description: 'Koneksi ke internet',
            ),
            const SizedBox(height: 12),

            _buildStatusCard(
              title: 'DNS Resolution',
              status: _hostnameResolved,
              icon: Icons.dns,
              description: 'Resolve hostname Supabase',
            ),
            const SizedBox(height: 12),

            _buildStatusCard(
              title: 'Supabase Connection',
              status: _supabaseConnected,
              icon: Icons.cloud,
              description: 'Koneksi ke database',
            ),
            const SizedBox(height: 32),

            // Action Buttons
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _checkConnectionStatus,
                icon: const Icon(Icons.refresh),
                label: const Text('Periksa Ulang'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushReplacementNamed('/login');
                },
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Login'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard({
    required String title,
    required bool status,
    required IconData icon,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: status ? Colors.green : Colors.red,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: status ? Colors.green : Colors.red,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Icon(
            status ? Icons.check_circle : Icons.cancel,
            color: status ? Colors.green : Colors.red,
            size: 20,
          ),
        ],
      ),
    );
  }
}
