class CartItem {
  final String id;
  final String storeId;
  final String storeName;
  final String storeAddress;
  final String productId;
  final String productName;
  final int quantity;
  final double price;
  final String imageUrl;
  final String variant;
  final int stock;

  CartItem({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.storeAddress,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.imageUrl,
    this.variant = '',
    this.stock = 0,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'].toString(),
      storeId: (json['store_id']?.toString() ?? ''),
      storeName: json['store_name'] ?? 'Cửa hàng',
      storeAddress: json['store_address'] ?? '',
      productId: json['product_id'].toString(),
      productName: json['product_name'] ?? 'Sản phẩm',
      price: double.parse(json['price'].toString()),
      quantity: json['quantity'] ?? 1,
      imageUrl: json['image_url'] ?? '',
      variant: json['variant'] ?? '',
      stock: json['stock'] ?? 0,
    );
  }

  // Hàm copyWith để cập nhật số lượng dễ dàng (tạo ra object mới từ object cũ)
  CartItem copyWith({
    String? id,
    String? storeId,
    String? storeName,
    String? storeAddress,
    String? productId,
    String? productName,
    int? quantity,
    double? price,
    String? imageUrl,
    String? variant,
    int? stock,
  }) {
    return CartItem(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      variant: variant ?? this.variant,
      stock: stock ?? this.stock,
    );
  }
}
