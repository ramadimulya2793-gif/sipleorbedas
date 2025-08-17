import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_booking_service.dart';

class TargetService extends ChangeNotifier {
  static final TargetService _instance = TargetService._internal();
  factory TargetService() => _instance;
  TargetService._internal();

  double _yearlyTarget = 0; // Default target 0
  double _currentRevenue = 0.0; // Will be updated from booking service
  bool _isUsingRealData = true; // Flag to track if using real data or manual

  double get yearlyTarget => _yearlyTarget;
  double get currentRevenue => _currentRevenue;
  double get progressPercentage =>
      _yearlyTarget > 0 ? _currentRevenue / _yearlyTarget : 0.0;
  bool get isUsingRealData => _isUsingRealData;

  // Load target from SharedPreferences
  Future<void> loadTarget() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _yearlyTarget = prefs.getDouble('yearly_target') ?? 0; // Default to 0
      print('🔍 Debug: TargetService - Loaded yearly_target: $_yearlyTarget');

      // Get current revenue from Supabase booking service (REAL DATA)
      await updateCurrentRevenue();

      notifyListeners();
      print('🔍 Debug: TargetService - notifyListeners called in loadTarget');
    } catch (e) {
      print('Error loading target: $e');
    }
  }

  // Save target to SharedPreferences
  Future<void> saveTarget(double target) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('yearly_target', target);
      _yearlyTarget = target;
      print('🔍 Debug: TargetService - Saved yearly_target: $_yearlyTarget');
      notifyListeners();
      print('🔍 Debug: TargetService - notifyListeners called in saveTarget');
    } catch (e) {
      print('Error saving target: $e');
    }
  }

  // Update current revenue from Supabase booking service (REAL DATA)
  Future<void> updateCurrentRevenue() async {
    try {
      print('🔄 Updating current revenue from REAL database...');
      final bookingService = SupabaseBookingService();

      // Get yearly revenue from real booking data
      final yearlyRevenue = await bookingService.getYearlyRevenue();
      _currentRevenue = yearlyRevenue;
      _isUsingRealData = true;

      print('💰 Real yearly revenue: ${formatCurrency(_currentRevenue)}');
      notifyListeners();
    } catch (e) {
      print('Error updating revenue from real data: $e');
      // Fallback to statistics method if yearly revenue fails
      try {
        final bookingService = SupabaseBookingService();
        final statistics = await bookingService.getBookingStatistics();
        _currentRevenue = statistics['yearlyRevenue'] ?? 0.0;
        _isUsingRealData = true;
        print('💰 Fallback real revenue: ${formatCurrency(_currentRevenue)}');
        notifyListeners();
      } catch (e2) {
        print('Error in fallback revenue update: $e2');
      }
    }
  }

  // Set current revenue manually (for demo/testing purposes)
  Future<void> setCurrentRevenue(double revenue) async {
    try {
      _currentRevenue = revenue;
      _isUsingRealData = false; // Mark as manual data
      notifyListeners();
      print('💰 Current revenue set manually to: ${formatCurrency(revenue)}');
    } catch (e) {
      print('Error setting revenue: $e');
    }
  }

  // Set current revenue to match target (for demo)
  Future<void> setRevenueToTarget() async {
    try {
      _currentRevenue = _yearlyTarget;
      _isUsingRealData = false; // Mark as manual data
      notifyListeners();
      print(
          '💰 Current revenue set to target: ${formatCurrency(_yearlyTarget)}');
    } catch (e) {
      print('Error setting revenue to target: $e');
    }
  }

  // Set current revenue to percentage of target
  Future<void> setRevenueToPercentage(double percentage) async {
    try {
      _currentRevenue = _yearlyTarget * (percentage / 100);
      _isUsingRealData = false; // Mark as manual data
      notifyListeners();
      print(
          '💰 Current revenue set to $percentage% of target: ${formatCurrency(_currentRevenue)}');
    } catch (e) {
      print('Error setting revenue to percentage: $e');
    }
  }

  // Reset current revenue to real data from database
  Future<void> resetToRealData() async {
    try {
      print('🔄 Resetting to real data from database...');
      await updateCurrentRevenue();
      print('✅ Reset to real data completed');
    } catch (e) {
      print('Error resetting to real data: $e');
    }
  }

  // Format currency
  String formatCurrency(double amount) {
    return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match match) => '${match[1]}.',
        )}';
  }
}