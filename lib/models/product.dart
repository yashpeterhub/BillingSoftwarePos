class Product {
  final String? id;
  final String name;
  final String barcode;
  final double price;
  final int stock;
  final String? category;
  final double? weight;
  final String? unit;
  final String? imageUrl;
  final DateTime? createdAt;

  const Product({
    this.id,
    required this.name,
    required this.barcode,
    required this.price,
    this.stock = 0,
    this.category,
    this.weight,
    this.unit,
    this.imageUrl,
    this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id']?.toString(),
        name: json['name'] as String,
        barcode: json['barcode'] as String,
        price: (json['price'] as num).toDouble(),
        stock: (json['stock'] as num?)?.toInt() ?? 0,
        category: json['category'] as String?,
        weight: (json['weight'] as num?)?.toDouble(),
        unit: json['unit'] as String?,
        imageUrl: json['image_url'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'] as String)?.toLocal()
            : null,
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'barcode': barcode,
        'price': price,
        'stock': stock,
        if (category != null) 'category': category,
        if (weight != null) 'weight': weight,
        if (unit != null) 'unit': unit,
        if (imageUrl != null) 'image_url': imageUrl,
      };

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    double? price,
    int? stock,
    String? category,
    String? imageUrl,
    DateTime? createdAt,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        barcode: barcode ?? this.barcode,
        price: price ?? this.price,
        stock: stock ?? this.stock,
        category: category ?? this.category,
        weight: weight ?? this.weight,
        unit: unit ?? this.unit,
        imageUrl: imageUrl ?? this.imageUrl,
        createdAt: createdAt ?? this.createdAt,
      );
}
