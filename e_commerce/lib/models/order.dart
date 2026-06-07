import 'package:e_commerce/utils/api_constants.dart';

class Order {
  final int id;
  final String userId;
  final String userName;
  final double totalAmount;
  final String status;
  final String address;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.userId,
    required this.userName,
    required this.totalAmount,
    required this.status,
    required this.address,
    required this.createdAt,
    required this.items,
  });

  // Đây là hàm mà code của bạn đang báo thiếu
  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      userId: json['user_id'].toString(),
      userName: json['user_name'] ?? 'Khách hàng',
      totalAmount: double.parse(json['total_amount'].toString()),
      status: json['status'],
      address: json['address'],
      createdAt: DateTime.parse(json['created_at']),
      items:
          (json['items'] as List)
              .map((item) => OrderItem.fromJson(item))
              .toList(),
    );
  }
}

class OrderItem {
  final int productId;
  final String productName;
  final String productImage;
  final int quantity;
  final double price;
  final String storeId;
  final String variant;
  OrderItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.quantity,
    required this.price,
    required this.storeId,
    required this.variant,
  });
  double get totalPrice => price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'price': price,
      'quantity': quantity,
      'productImage': productImage,
      'storeId': storeId,
    };
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    String? img = json['product_image'];
    if (img != null && !img.startsWith('http')) {
      img = '${ApiConstants.host}$img';
    }

    return OrderItem(
      productId: json['product'],
      productName: json['product_name'] ?? 'Sản phẩm',
      productImage: img ?? '',
      quantity: json['quantity'],
      price: double.parse(json['price'].toString()),
      storeId: json['store_id'].toString(),
      variant: json['variant'] ?? '',
    );
  }
}
