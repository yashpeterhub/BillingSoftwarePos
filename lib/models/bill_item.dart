class BillItem {
  final String? id;
  final String billId;
  final String productId;
  final String productName;
  final String barcode;
  final double unitPrice;
  final int quantity;
  final double subtotal;
  final double? weight;
  final String? unit;

  const BillItem({
    this.id,
    required this.billId,
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
    this.weight,
    this.unit,
  });

  factory BillItem.fromJson(Map<String, dynamic> json) => BillItem(
        id: json['id']?.toString(),
        billId: json['bill_id']?.toString() ?? '',
        productId: json['product_id']?.toString() ?? '',
        productName: json['product_name'] as String,
        barcode: json['barcode'] as String? ?? '',
        unitPrice: (json['unit_price'] as num).toDouble(),
        quantity: (json['quantity'] as num).toInt(),
        subtotal: (json['subtotal'] as num).toDouble(),
        weight: (json['weight'] as num?)?.toDouble(),
        unit: json['unit'] as String?,
      );
}
