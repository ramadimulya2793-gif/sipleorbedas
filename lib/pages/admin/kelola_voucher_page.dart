import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/voucher_service.dart';

class KelolaVoucherPage extends StatefulWidget {
  const KelolaVoucherPage({super.key});

  @override
  State<KelolaVoucherPage> createState() => _KelolaVoucherPageState();
}

class _KelolaVoucherPageState extends State<KelolaVoucherPage> {
  final VoucherService _voucherService = VoucherService();
  List<Map<String, dynamic>> _vouchers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final vouchers = await _voucherService.getAllVouchers();
      setState(() {
        _vouchers = vouchers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching vouchers: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Voucher Kompensasi'),
        backgroundColor: const Color.fromARGB(255, 0, 61, 41),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _vouchers.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada voucher kompensasi yang dibuat.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SizedBox(
                    width: double.infinity,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('User Name')),
                        DataColumn(label: Text('Voucher Code')),
                        DataColumn(label: Text('Description')),
                        DataColumn(label: Text('Created At')),
                        DataColumn(label: Text('Expires At')),
                        DataColumn(label: Text('Is Used')),
                      ],
                      rows: _vouchers.map((voucher) {
                        final profile = voucher['profiles'] as Map<String, dynamic>?;
                        final userName = profile?['name'] ?? 'N/A';
                        return DataRow(
                          cells: [
                            DataCell(Text(userName)),
                            DataCell(Text(voucher['code'] ?? 'N/A')),
                            DataCell(Text(voucher['description'] ?? 'N/A')),
                            DataCell(Text(DateFormat('yyyy-MM-dd').format(DateTime.parse(voucher['created_at'])))),
                            DataCell(Text(DateFormat('yyyy-MM-dd').format(DateTime.parse(voucher['expires_at'])))),
                            DataCell(Text(voucher['is_used'].toString())),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
    );
  }
}