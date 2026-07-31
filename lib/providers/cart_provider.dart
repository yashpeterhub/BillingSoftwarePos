import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/bill.dart';


class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  String? _editingBillId;
  String? _editingBillNumber;

  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.length;
  bool get isEmpty => _items.isEmpty;
  String? get editingBillId => _editingBillId;
  String? get editingBillNumber => _editingBillNumber;
  bool get isEditing => _editingBillId != null;

  double get subtotal =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

  double get totalAmount => subtotal;

  void loadFromBill(Bill bill) {
    _items.clear();
    for (final item in bill.items) {
      _items.add(CartItem(
        productId: item.productId,
        productName: item.productName,
        barcode: item.barcode ?? '',
        unitPrice: item.unitPrice,
        quantity: item.quantity,
        weight: item.weight,
        unit: item.unit,
        availableStock: 999, // Unknown for past bills, set high
      ));
    }
    _editingBillId = bill.id;
    _editingBillNumber = bill.billNumber;
    notifyListeners();
  }

  void addProduct(Product product) {
    final existingIndex =
        _items.indexWhere((i) => i.barcode == product.barcode);
    if (existingIndex >= 0) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem(
        productId: product.id ?? '',
        productName: product.name,
        barcode: product.barcode,
        unitPrice: product.price,
        quantity: 1,
        weight: product.weight,
        unit: product.unit,
        imageUrl: product.imageUrl,
        availableStock: product.stock,
      ));
    }
    notifyListeners();
  }


  void incrementQty(String barcode) {
    final index = _items.indexWhere((i) => i.barcode == barcode);
    if (index >= 0) {
      _items[index].quantity++;
      notifyListeners();
    }
  }

  void decrementQty(String barcode) {
    final index = _items.indexWhere((i) => i.barcode == barcode);
    if (index >= 0) {
      if (_items[index].quantity > 1) {
        _items[index].quantity--;
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
    }
  }

  void setQty(String barcode, int qty) {
    final index = _items.indexWhere((i) => i.barcode == barcode);
    if (index >= 0) {
      if (qty <= 0) {
        _items.removeAt(index);
      } else {
        _items[index].quantity = qty;
      }
      notifyListeners();
    }
  }

  void removeItem(String barcode) {
    _items.removeWhere((i) => i.barcode == barcode);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _editingBillId = null;
    _editingBillNumber = null;
    notifyListeners();
  }
}

