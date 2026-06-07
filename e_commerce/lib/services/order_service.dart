import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_commerce/models/cart.dart';
import 'package:e_commerce/models/order.dart'; // Đảm bảo bạn có file model này hoặc comment lại nếu chưa dùng
import 'package:e_commerce/utils/api_constants.dart';

class OrderService with ChangeNotifier {
  // 1. Gửi đơn hàng lên Server (Checkout)
  Future<bool> placeOrder({
    required List<CartItem> items,
    required String address,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // --- SỬA LỖI QUAN TRỌNG TẠI ĐÂY ---
      // Key đúng phải là 'user_token' (khớp với file auth_service.dart)
      final token = prefs.getString('user_token');

      if (token == null) {
        print('Lỗi: Chưa tìm thấy Token đăng nhập');
        return false;
      }

      // Chuẩn bị dữ liệu JSON chuẩn với Backend Django
      final Map<String, dynamic> orderData = {
        'shipping_address': address,
        // 'payment_method': 'cod', // Backend chưa hỗ trợ trường này nên tạm bỏ qua
        'items':
            items
                .map(
                  (item) => {
                    // Chuyển ID sang số nguyên (int) để Django dễ xử lý
                    'product_id': int.parse(item.productId),
                    'quantity': item.quantity,
                    'variant': item.variant,
                  },
                )
                .toList(),
      };

      print("Đang gửi đơn hàng: ${json.encode(orderData)}"); // Log để debug

      final response = await http.post(
        Uri.parse(ApiConstants.orders),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token', // Django Token Auth
        },
        body: json.encode(orderData),
      );

      print("Kết quả đặt hàng: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 201) {
        return true; // Thành công (Created)
      } else {
        return false;
      }
    } catch (e) {
      print('Exception placeOrder: $e');
      return false;
    }
  }

  // 2. Lấy danh sách đơn hàng của tôi
  Future<List<Order>> fetchMyOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');

      if (token == null) return [];

      final response = await http.get(
        Uri.parse(ApiConstants.orders),
        headers: {'Authorization': 'Token $token'},
      );

      if (response.statusCode == 200) {
        final decodedData = json.decode(utf8.decode(response.bodyBytes));
        List<dynamic> dataList;
        if (decodedData is Map<String, dynamic> &&
            decodedData.containsKey('results')) {
          dataList = decodedData['results']; // Lấy list từ khóa results
        } else if (decodedData is List) {
          dataList = decodedData; // Nếu không phân trang
        } else {
          dataList = [];
        }
        return dataList.map((json) => Order.fromJson(json)).toList();
      }
    } catch (e) {
      print('Exception fetchMyOrders: $e');
    }
    return [];
  }

  // Chỉ lấy đơn hàng do khách đặt của shop mình
  Future<List<Order>> fetchSellerOrders(String token) async {
    // Thêm tham số as_seller=true vào đuôi URL
    final url = Uri.parse('${ApiConstants.orders}?as_seller=true');
    try {
      final response = await http.get(
        url,
        headers: {'Authorization': 'Token $token'},
      );
      if (response.statusCode == 200) {
        final decodedData = json.decode(utf8.decode(response.bodyBytes));
        List<dynamic> dataList;
        if (decodedData is Map<String, dynamic> &&
            decodedData.containsKey('results')) {
          dataList = decodedData['results'];
        } else if (decodedData is List) {
          dataList = decodedData;
        } else {
          dataList = [];
        }
        return dataList.map((json) => Order.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      throw Exception('Lỗi kết nối: $e');
    }
  }

  Future<bool> submitOrder({
    required List<CartItem> cartItems,
    required String shippingAddress,
    required double shippingFee,
    required String token,
    List<String> voucherIds = const [],
  }) async {
    if (cartItems.isEmpty) return false;

    // 1. Chuyển đổi dữ liệu giỏ hàng thành định dạng Backend cần
    List<Map<String, dynamic>> orderItems = [];
    for (var item in cartItems) {
      orderItems.add({
        "product_id": int.parse(item.productId),
        "quantity": item.quantity,
        "variant": item.variant,
      });
    }

    Map<String, dynamic> orderData = {
      "items": orderItems,
      "shipping_address": shippingAddress,
      "shipping_fee": shippingFee,
      "voucher_ids": voucherIds,
    };

    // 2. Gọi API gửi lên Backend
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.orders),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode(orderData),
      );

      if (response.statusCode == 201) {
        return true;
      } else if (response.statusCode == 400) {
        // 👉 Bắt chính xác lỗi 400 từ Django
        final responseData = jsonDecode(response.body);
        throw Exception(
          responseData['error'] ??
              'Rất tiếc, sản phẩm đã hết hàng hoặc bị người khác mua mất.',
        );
      } else {
        throw Exception('Đã xảy ra lỗi hệ thống (${response.statusCode})');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> updateOrderStatus(String orderId, String newStatus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');

      if (token == null) return false;

      // Gọi API PATCH tới Django để chỉ cập nhật đúng trường status
      final url = Uri.parse('${ApiConstants.orders}$orderId/?as_seller=true');
      final response = await http.patch(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'status': newStatus}),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      return false;
    } catch (e) {
      print('Lỗi update status: $e');
      return false;
    }
  }
}
