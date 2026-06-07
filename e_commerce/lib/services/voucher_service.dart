import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:e_commerce/models/voucher.dart';
import 'package:e_commerce/utils/api_constants.dart';

class VoucherService with ChangeNotifier {
  List<Voucher> _vouchers = [];
  bool _isLoading = false;

  List<Voucher> get vouchers => _vouchers;
  bool get isLoading => _isLoading;

  // 👉 HÀM KHẮC PHỤC LỖI GIAO DIỆN (markNeedsBuild)
  // Lên lịch cập nhật giao diện vào khung hình tiếp theo để không bị xung đột
  void _safeNotifyListeners() {
    Future.microtask(() {
      notifyListeners();
    });
  }

  // 1. Lấy danh sách mã giảm giá của Shop
  Future<void> fetchMyVouchers(String token) async {
    _isLoading = true;
    _safeNotifyListeners();

    try {
      // Ép về URL chuẩn của Django (có dấu / ở cuối)
      String url = ApiConstants.vouchers;
      if (!url.endsWith('/')) url += '/';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        final decodedData = json.decode(utf8.decode(response.bodyBytes));
        if (decodedData is List) {
          _vouchers =
              decodedData.map((json) => Voucher.fromJson(json)).toList();
        } else if (decodedData is Map && decodedData.containsKey('results')) {
          _vouchers =
              (decodedData['results'] as List)
                  .map((json) => Voucher.fromJson(json))
                  .toList();
        }
      } else {
        // 👉 IN CHI TIẾT LỖI TỪ DJANGO ĐỂ DỄ FIX
        print('❌ Lỗi GET Backend: ${response.statusCode} - ${response.body}');
        throw Exception('Lỗi tải mã giảm giá từ Server');
      }
    } catch (e) {
      print('❌ Lỗi fetchMyVouchers: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // 2. Tạo mã mới
  Future<bool> createVoucher(Map<String, dynamic> data, String token) async {
    try {
      String url = ApiConstants.vouchers;
      if (!url.endsWith('/')) url += '/';

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode(data),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        await fetchMyVouchers(token); // Tải lại danh sách
        return true;
      } else {
        // 👉 IN CHI TIẾT LỖI TẠO MÃ TỪ DJANGO
        print('❌ Lỗi POST Backend: ${response.statusCode} - ${response.body}');
        final error = json.decode(utf8.decode(response.bodyBytes));

        // Trích xuất thông báo lỗi từ Django (thường nằm ở dạng list)
        String errorMessage = 'Lỗi tạo mã giảm giá';
        if (error is Map) {
          errorMessage =
              error.values.first is List
                  ? error.values.first[0].toString()
                  : error.values.first.toString();
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  // 3. Bật/Tắt trạng thái mã
  Future<void> toggleVoucherStatus(
    String voucherId,
    bool isActive,
    String token,
  ) async {
    try {
      String url = '${ApiConstants.vouchers}$voucherId/';

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'is_active': isActive}),
      );

      if (response.statusCode == 200) {
        await fetchMyVouchers(token);
      } else {
        print('❌ Lỗi PATCH Backend: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Lỗi cập nhật trạng thái: $e');
    }
  }

  List<Voucher> _availableVouchers = [];
  List<Voucher> get availableVouchers => _availableVouchers;

  Future<void> fetchAvailableVouchers(
    String token, {
    required List<String> productIds,
  }) async {
    _isLoading = true;
    _safeNotifyListeners();

    try {
      // Ép danh sách ID thành chuỗi (Ví dụ: 1,2,3)
      String idsParam = productIds.join(',');
      String url = '${ApiConstants.vouchers}available/?product_ids=$idsParam';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Token $token'},
      );

      if (response.statusCode == 200) {
        final decodedData = json.decode(utf8.decode(response.bodyBytes));
        if (decodedData is List) {
          _availableVouchers =
              decodedData.map((json) => Voucher.fromJson(json)).toList();
        }
      }
    } catch (e) {
      print('❌ Lỗi tải mã giảm giá cho người mua: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }
}
