import 'package:flutter/material.dart';
import '../services/compensation_voucher_service.dart';

class CompensationVoucherPage extends StatefulWidget {
  final String userId;

  const CompensationVoucherPage({super.key, required this.userId});

  @override
  _CompensationVoucherPageState createState() =>
      _CompensationVoucherPageState();
}

class _CompensationVoucherPageState extends State<CompensationVoucherPage> {
  final CompensationVoucherService _voucherService =
      CompensationVoucherService();
  List<Map<String, dynamic>> _vouchers = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final vouchers =
          await _voucherService.getUserCompensationVouchers(widget.userId);
      print('🔍 Vouchers loaded: $vouchers'); // Debug print
      setState(() {
        _vouchers = vouchers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal memuat voucher: $e';
        _isLoading = false;
      });
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voucher Kompensasi'),
        backgroundColor: Colors.purple,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _vouchers.isEmpty
                  ? const Center(child: Text('Tidak ada voucher kompensasi'))
                  : ListView.builder(
                      itemCount: _vouchers.length,
                      itemBuilder: (context, index) {
                        final voucher = _vouchers[index];
                        return Card(
                          margin: const EdgeInsets.all(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kode Voucher: ${voucher['code'] ?? 'N/A'}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Deskripsi: ${voucher['description'] ?? '-'}',
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Tanggal Kadaluarsa: ${_formatDate(voucher['expires_at'] ?? '')}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
