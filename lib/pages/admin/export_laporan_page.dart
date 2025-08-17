import 'package:flutter/material.dart';
import '../../services/target_service.dart';
import '../../services/supabase_booking_service.dart';
import '../../services/supabase_user_service.dart';
import '../../services/pdf_export_service.dart';
import '../../services/excel_export_service.dart';

class ExportLaporanPage extends StatefulWidget {
  const ExportLaporanPage({super.key});

  @override
  State<ExportLaporanPage> createState() => _ExportLaporanPageState();
}

class _ExportLaporanPageState extends State<ExportLaporanPage> {
  final TargetService _targetService = TargetService();
  final SupabaseBookingService _bookingService = SupabaseBookingService();
  final SupabaseUserService _userService = SupabaseUserService();
  final PdfExportService _pdfExportService = PdfExportService();
  final ExcelExportService _excelExportService = ExcelExportService();

  bool _isLoading = false;
  String _selectedPeriod = 'Harian';
  final List<String> _periods = ['Harian', 'Mingguan', 'Bulanan', 'Tahunan'];

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  Map<String, dynamic> _statistics = {
    'totalBookings': 0,
    'completedBookings': 0,
    'cancelledBookings': 0,
    'pendingBookings': 0,
    'totalRevenue': 0.0,
  };
  int _totalUsers = 0;
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _targetService.loadTarget();
      await _targetService.updateCurrentRevenue();

      final statistics = await _bookingService.getBookingStatistics();
      final users = await _userService.getAllUsers();
      final bookings = await _bookingService.getRecentBookings();

      if (mounted) {
        setState(() {
          _statistics = statistics;
          _totalUsers = users.length;
          _bookings = bookings;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: _startDate,
        end: _endDate,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color.fromARGB(255, 0, 61, 41),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color.fromARGB(255, 0, 61, 41),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _exportPDF() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final fileName =
          'Laporan_${_selectedPeriod}_${_formatDate(_startDate)}_${_formatDate(_endDate)}.pdf';

      // Load data sesuai periode yang dipilih
      final periodBookings =
          await _bookingService.getBookingsByDateRange(_startDate, _endDate);
      final periodStatistics = await _bookingService
          .getBookingStatisticsByDateRange(_startDate, _endDate);

      print('🔍 Debug: Loading data for PDF export');
      print('🔍 Debug: Start date: $_startDate, End date: $_endDate');
      print('🔍 Debug: Found ${periodBookings.length} bookings for period');
      print('🔍 Debug: Statistics: $periodStatistics');

      await _pdfExportService.exportLaporanPDF(
        fileName: fileName,
        period: _selectedPeriod,
        startDate: _startDate,
        endDate: _endDate,
        statistics: periodStatistics,
        totalUsers: _totalUsers,
        bookings: periodBookings,
        targetService: _targetService,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF berhasil diexport: $fileName'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal export PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _exportExcel() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final fileName =
          'Laporan_${_selectedPeriod}_${_formatDate(_startDate)}_${_formatDate(_endDate)}.xlsx';

      // Load data sesuai periode yang dipilih
      final periodBookings =
          await _bookingService.getBookingsByDateRange(_startDate, _endDate);
      final periodStatistics = await _bookingService
          .getBookingStatisticsByDateRange(_startDate, _endDate);

      print('🔍 Debug: Loading data for Excel export');
      print('🔍 Debug: Start date: $_startDate, End date: $_endDate');
      print('🔍 Debug: Found ${periodBookings.length} bookings for period');
      print('🔍 Debug: Statistics: $periodStatistics');

      await _excelExportService.exportLaporanExcel(
        fileName: fileName,
        period: _selectedPeriod,
        startDate: _startDate,
        endDate: _endDate,
        statistics: periodStatistics,
        totalUsers: _totalUsers,
        bookings: periodBookings,
        targetService: _targetService,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Excel berhasil diexport: $fileName'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal export Excel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Export Laporan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        backgroundColor: const Color.fromARGB(255, 0, 61, 41),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color.fromARGB(255, 0, 61, 41),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Section
                  _buildHeaderSection(),
                  const SizedBox(height: 32),

                  // Period Selection
                  _buildPeriodSelection(),
                  const SizedBox(height: 24),

                  // Date Range Selection
                  _buildDateRangeSelection(),
                  const SizedBox(height: 32),

                  // Export Options
                  _buildExportOptions(),
                  const SizedBox(height: 32),

                  // Preview Section
                  _buildPreviewSection(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color.fromARGB(255, 0, 61, 41),
            Color.fromARGB(255, 0, 90, 71)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(255, 0, 61, 41).withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.file_download,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Export Laporan',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Download laporan dalam format PDF atau Excel',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today,
                color: Color.fromARGB(255, 0, 61, 41),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Text(
                'Pilih Periode Laporan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 0, 61, 41),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: _periods.map((period) {
              final isSelected = _selectedPeriod == period;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedPeriod = period;
                      _updateDateRange();
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color.fromARGB(255, 0, 61, 41)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? const Color.fromARGB(255, 0, 61, 41)
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _getPeriodIcon(period),
                          color:
                              isSelected ? Colors.white : Colors.grey.shade600,
                          size: 24,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          period,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  IconData _getPeriodIcon(String period) {
    switch (period) {
      case 'Harian':
        return Icons.today;
      case 'Mingguan':
        return Icons.view_week;
      case 'Bulanan':
        return Icons.calendar_month;
      case 'Tahunan':
        return Icons.calendar_view_month;
      default:
        return Icons.calendar_today;
    }
  }

  void _updateDateRange() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'Harian':
        _startDate = DateTime(now.year, now.month, now.day);
        _endDate = DateTime(now.year, now.month, now.day);
        break;
      case 'Mingguan':
        _startDate = now.subtract(Duration(days: now.weekday - 1));
        _endDate = _startDate.add(const Duration(days: 6));
        break;
      case 'Bulanan':
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0);
        break;
      case 'Tahunan':
        _startDate = DateTime(now.year, 1, 1);
        _endDate = DateTime(now.year, 12, 31);
        break;
    }
    setState(() {});
  }

  Widget _buildDateRangeSelection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.date_range,
                color: Color.fromARGB(255, 0, 61, 41),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Text(
                'Rentang Tanggal',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 0, 61, 41),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildDateCard(
                    'Dari Tanggal', _startDate, Icons.calendar_today),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.arrow_forward,
                color: Color.fromARGB(255, 0, 61, 41),
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDateCard(
                    'Sampai Tanggal', _endDate, Icons.calendar_today),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectDateRange,
              icon: const Icon(Icons.edit_calendar),
              label: const Text('Ubah Rentang Tanggal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 0, 61, 41),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateCard(String title, DateTime date, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 0, 61, 41).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color.fromARGB(255, 0, 61, 41).withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: const Color.fromARGB(255, 0, 61, 41),
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formatDate(date),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 0, 61, 41),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportOptions() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.download,
                color: Color.fromARGB(255, 0, 61, 41),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Text(
                'Pilih Format Export',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 0, 61, 41),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildExportCard(
                  'PDF',
                  'Export ke PDF',
                  Icons.picture_as_pdf,
                  const Color(0xFFEF4444),
                  _exportPDF,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildExportCard(
                  'Excel',
                  'Export ke Excel',
                  Icons.table_chart,
                  const Color(0xFF10B981),
                  _exportExcel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExportCard(String title, String subtitle, IconData icon,
      Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.preview,
                color: Color.fromARGB(255, 0, 61, 41),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Text(
                'Preview Data',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 0, 61, 41),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildPreviewCard(
                  'Total User',
                  _totalUsers.toString(),
                  Icons.people,
                  const Color(0xFF0EA5E9),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPreviewCard(
                  'Total Booking',
                  _statistics['totalBookings'].toString(),
                  Icons.book_online,
                  const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPreviewCard(
                  'Pendapatan',
                  _bookingService.formatCurrency(_statistics['totalRevenue']),
                  Icons.attach_money,
                  const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
