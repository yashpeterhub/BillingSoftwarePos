class CartItem {
  final String productId;
  final String productName;
  final String barcode;
  final double unitPrice;
  int quantity;
  final double? weight;
  final String? unit;
  final String? imageUrl;
  final int? availableStock;

  CartItem({
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.unitPrice,
    this.quantity = 1,
    this.weight,
    this.unit,
    this.imageUrl,
    this.availableStock,
  });


  double get subtotal => unitPrice * quantity;
  double get total => subtotal;

  CartItem copyWith({int? quantity}) => CartItem(
        productId: productId,
        productName: productName,
        barcode: barcode,
        unitPrice: unitPrice,
        quantity: quantity ?? this.quantity,
        weight: weight,
        unit: unit,
        imageUrl: imageUrl,
        availableStock: availableStock,
      );


  Map<String, dynamic> toBillItem(String billId) => {
        'bill_id': billId,
        'product_id': productId,
        'product_name': productName,
        'barcode': barcode,
        'unit_price': unitPrice,
        'quantity': quantity,
        'subtotal': subtotal,
        if (weight != null) 'weight': weight,
        if (unit != null) 'unit': unit,
      };
}
