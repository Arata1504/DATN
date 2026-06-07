import 'dart:convert';
import 'package:e_commerce/utils/api_constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:e_commerce/models/store.dart';

class StoreService with ChangeNotifier {
  Store? _currentStore;
  bool _isLoading = false;

  Store? get currentStore => _currentStore;

  String? get currentStoreId => _currentStore?.id.toString();

  bool get isLoading => _isLoading;

  // ─── 1. LẤY THÔNG TIN CỬA HÀNG ───
  Future<void> fetchMyStore(String token) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Xử lý an toàn đường dẫn URL (tránh tình trạng /storesmy_store/)
      String baseUrl = ApiConstants.stores;
      if (!baseUrl.endsWith('/')) baseUrl += '/';
      final url = Uri.parse('${baseUrl}my_store/');

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        if (data is List && data.isNotEmpty) {
          _currentStore = Store.fromMap(data[0]);
        } else {
          _currentStore = Store.fromMap(data);
        }
      }
    } catch (e) {
      print('Lỗi mạng khi tải cửa hàng: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ─── 2. CẬP NHẬT THÔNG TIN CỬA HÀNG (Tính năng mở rộng) ───
  Future<void> updateStore(Store store, String token) async {
    try {
      final url = Uri.parse('${ApiConstants.stores}${store.id}/');

      final response = await http.patch(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        // Gọi hàm toMap() để tự động ép các trường về chuẩn snake_case của CSDL Django
        body: json.encode(store.toMap()),
      );

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        _currentStore = Store.fromMap(data); // Cập nhật lại state cục bộ
        notifyListeners();
      } else {
        throw Exception('Lỗi cập nhật: ${response.body}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> registerStore(Store store, String token) async {
    // Trỏ thẳng vào thư mục gốc của stores (Không thêm chữ register)
    String baseUrl = ApiConstants.stores;
    if (!baseUrl.endsWith('/')) baseUrl += '/';
    final uri = Uri.parse(baseUrl);

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        // Gọi hàm toMap() để lấy dữ liệu
        body: json.encode(store.toMap()),
      );

      // Nếu Django trả về 201 (Created) hoặc 200 (OK) -> Thành công
      if (response.statusCode == 201 || response.statusCode == 200) {
        print('✅ Đăng ký cửa hàng thành công!');
        return;
      } else {
        // NẾU BỊ LỖI 400, ĐOẠN NÀY SẼ IN RA CHÍNH XÁC LÝ DO
        final errorBody = utf8.decode(response.bodyBytes);
        print('🛑 LỖI TỪ DJANGO: $errorBody');

        // Ném lỗi ra màn hình UI
        throw Exception(errorBody);
      }
    } catch (e) {
      throw Exception('$e');
    }
  }
}
