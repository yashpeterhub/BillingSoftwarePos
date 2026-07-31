import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../services/supabase_service.dart';

class ProductProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService();
  StreamSubscription<List<Product>>? _subscription;

  ProductProvider() {
    _initRealtimeSync();
  }

  void _initRealtimeSync() {
    _subscription = _service.getProductsStream().listen((updatedProducts) {
      _products = updatedProducts;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Realtime sync error: $e');
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  List<Product> _products = [];
  bool _isLoading = false;
  bool _isLowStockFilter = false;
  String? _error;

  List<Product> get products => _isLowStockFilter 
    ? _products.where((p) => p.stock < 10).toList() 
    : _products;
  bool get isLoading => _isLoading;
  bool get isLowStockFilter => _isLowStockFilter;
  String? get error => _error;

  void toggleLowStockFilter() {
    _isLowStockFilter = !_isLowStockFilter;
    notifyListeners();
  }

  Future<void> fetchProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _products = await _service.getAllProducts();
    } catch (e) {
      _error = e.toString();
      debugPrint('ProductProvider.fetchProducts error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchProducts(String query) async {
    _isLoading = true;
    notifyListeners();
    try {
      _products = await _service.searchProducts(query);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Product?> getByBarcode(String barcode) async {
    try {
      return await _service.getProductByBarcode(barcode);
    } catch (e) {
      debugPrint('getByBarcode error: $e');
      return null;
    }
  }

  Future<bool> addProduct(Product product, {String? imagePath}) async {
    try {
      Product saved = await _service.insertProduct(product);
      if (imagePath != null) {
        final imageUrl = await _service.uploadProductImage(imagePath, saved.id!);
        if (imageUrl != null) {
          saved = await _service.updateProduct(saved.copyWith(imageUrl: imageUrl));
        }
      }
      _products.add(saved);
      _products.sort((a, b) => a.name.compareTo(b.name));
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(Product product, {String? imagePath}) async {
    try {
      Product updated = product;
      if (imagePath != null) {
        final imageUrl = await _service.uploadProductImage(imagePath, product.id!);
        if (imageUrl != null) {
          updated = product.copyWith(imageUrl: imageUrl);
        }
      }
      final result = await _service.updateProduct(updated);
      final idx = _products.indexWhere((p) => p.id == result.id);
      if (idx >= 0) _products[idx] = result;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      await _service.deleteProduct(id);
      _products.removeWhere((p) => p.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
