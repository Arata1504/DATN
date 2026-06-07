import 'package:flutter/material.dart';

class AppConstants {
  static const List<String> productCategories = [
    'Điện tử',
    'Thời trang',
    'Gia dụng',
    'Sách',
    'Đồ chơi',
    'Thể thao',
    'Làm đẹp',
    'Sức khỏe',
    'Nhà cửa',
    'Đồ ăn',
  ];

  static const List<String> orderStatuses = [
    'pending',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  static const Map<String, String> orderStatusNames = {
    'pending': 'Chờ xử lý',
    'processing': 'Đang xử lý',
    'shipped': 'Đang giao hàng',
    'delivered': 'Đã giao hàng',
    'cancelled': 'Đã hủy',
  };

  static const Map<String, Color> orderStatusColors = {
    'pending': Colors.orange,
    'processing': Colors.blue,
    'shipped': Colors.purple,
    'delivered': Colors.green,
    'cancelled': Colors.red,
  };
}
