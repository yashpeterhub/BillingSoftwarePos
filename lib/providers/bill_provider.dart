import 'package:flutter/foundation.dart';
import '../models/bill.dart';
import '../models/cart_item.dart';
import '../services/supabase_service.dart';

class BillProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService();

  List<Bill> _bills = [];
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic> _stats = {};

  List<Bill> get bills => _bills;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic> get stats => _stats;

  int get billsToday => int.tryParse(_stats['bills_today']?.toString() ?? '0') ?? 0;
  double get revenueToday => double.tryParse(_stats['revenue_today']?.toString() ?? '0') ?? 0.0;
  int get productCount => int.tryParse(_stats['product_count']?.toString() ?? '0') ?? 0;

  Future<void> fetchBills() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _bills = await _service.getAllBills();
    } catch (e) {
      _error = e.toString();
      debugPrint('BillProvider.fetchBills error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchStats() async {
    try {
      _stats = await _service.getDailyStats();
      notifyListeners();
    } catch (e) {
      debugPrint('BillProvider.fetchStats error: $e');
    }
  }

  Future<Bill?> saveBill({
    required List<CartItem> items,
    required double discount,
    String? customerName,
    String? customerPhone,
    String? paymentMethod,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final bill = await _service.saveBill(
        items: items,
        discount: discount,
        customerName: customerName,
        customerPhone: customerPhone,
        paymentMethod: paymentMethod,
      );
      _bills.insert(0, bill);
      await fetchStats();
      notifyListeners();
      return bill;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Bill?> updateBill({
    required String billId,
    required List<CartItem> items,
    required double discount,
    String? customerName,
    String? customerPhone,
    String? paymentMethod,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final bill = await _service.updateExistingBill(
        billId: billId,
        items: items,
        discount: discount,
        customerName: customerName,
        customerPhone: customerPhone,
        paymentMethod: paymentMethod,
      );
      // Update in local list
      final index = _bills.indexWhere((b) => b.id == billId);
      if (index >= 0) {
        _bills[index] = bill;
      }
      await fetchStats();
      notifyListeners();
      return bill;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}


