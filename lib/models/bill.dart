import 'bill_item.dart';

class Bill {
  final String? id;
  final String billNumber;
  final double totalAmount;
  final double discount;
  final double finalAmount;
  final String? cashierName;
  final String? terminalId;
  final DateTime createdAt;
  final List<BillItem> items;

  const Bill({
    this.id,
    required this.billNumber,
    required this.totalAmount,
    this.discount = 0,
    required this.finalAmount,
    this.cashierName,
    this.terminalId,
    this.customerName,
    this.customerPhone,
    this.paymentMethod,
    required this.createdAt,
    this.items = const [],
  });

  final String? customerName;
  final String? customerPhone;
  final String? paymentMethod;


  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  factory Bill.fromJson(Map<String, dynamic> json, {List<BillItem>? items}) => Bill(
        id: json['id']?.toString(),
        billNumber: json['bill_number'] as String,
        totalAmount: (json['total_amount'] as num).toDouble(),
        discount: (json['discount'] as num?)?.toDouble() ?? 0,
        finalAmount: (json['final_amount'] as num).toDouble(),
        cashierName: json['cashier_name'] as String?,
        terminalId: json['terminal_id'] as String?,
        customerName: json['customer_name'] as String?,
        customerPhone: json['customer_phone'] as String?,
        paymentMethod: json['payment_method'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)?.toLocal() ?? DateTime.now()
            : DateTime.now(),
        items: items ?? [],
      );

  Map<String, dynamic> toJson() => {
        'bill_number': billNumber,
        'total_amount': totalAmount,
        'discount': discount,
        'final_amount': finalAmount,
        if (cashierName != null) 'cashier_name': cashierName,
        if (terminalId != null) 'terminal_id': terminalId,
        if (customerName != null) 'customer_name': customerName,
        if (customerPhone != null) 'customer_phone': customerPhone,
        if (paymentMethod != null) 'payment_method': paymentMethod,
      };

}
