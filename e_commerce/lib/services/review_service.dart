import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:e_commerce/utils/api_constants.dart';
import 'package:e_commerce/models/review.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewService {
  Future<List<Review>> fetchMyReviews() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString(
        'user_token',
      ); // Đảm bảo đúng key lưu token của bạn

      if (token == null) return [];

      // Truyền param my_reviews=true và đính kèm Token bảo mật
      final response = await http.get(
        Uri.parse('${ApiConstants.review}?my_reviews=true'),
        headers: {'Authorization': 'Token $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        return data.map((json) => Review.fromJson(json)).toList();
      }
    } catch (e) {
      print('Lỗi fetchMyReviews: $e');
    }
    return [];
  }

  // Lấy danh sách đánh giá, có thể lọc theo Số sao (rating) hoặc Có hình ảnh (hasImage)
  Future<List<Review>> fetchReviews(
    String productId, {
    int? rating,
    bool? hasImage,
  }) async {
    try {
      String url = '${ApiConstants.review}?product_id=$productId';

      if (rating != null && rating > 0) url += '&rating=$rating';
      if (hasImage == true) url += '&has_image=true';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final decodedData = json.decode(utf8.decode(response.bodyBytes));

        List<dynamic> dataList;

        // 👉 SỬA ĐOẠN NÀY: Kiểm tra kỹ định dạng dữ liệu
        if (decodedData is Map<String, dynamic> &&
            decodedData.containsKey('results')) {
          // Nếu API trả về phân trang (có 'results')
          dataList = decodedData['results'];
        } else if (decodedData is List) {
          // Nếu API trả về trực tiếp một danh sách
          dataList = decodedData;
        } else {
          dataList = [];
        }

        return dataList.map((json) => Review.fromJson(json)).toList();
      }
    } catch (e) {
      print('Lỗi fetchReviews: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> submitReview({
    required String productId,
    required int rating,
    required String content,
    required String variant,
    List<XFile>? images,
  }) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString(
        'user_token',
      ); // Hoặc key bạn đang lưu token

      if (token == null) {
        return {'success': false, 'message': 'Vui lòng đăng nhập!'};
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.review),
      );
      request.headers['Authorization'] = 'Token $token';

      request.fields['product_id'] = productId;
      request.fields['rating'] = rating.toString();
      request.fields['content'] = content;
      request.fields['variant'] = variant;

      // Đính kèm danh sách hình ảnh
      if (images != null && images.isNotEmpty) {
        for (var img in images) {
          if (kIsWeb) {
            // Trên Web: Đọc file ra thành mảng Byte
            final bytes = await img.readAsBytes();
            request.files.add(
              http.MultipartFile.fromBytes('images', bytes, filename: img.name),
            );
          } else {
            // Trên Điện thoại: Đọc từ đường dẫn vật lý
            request.files.add(
              await http.MultipartFile.fromPath('images', img.path),
            );
          }
        }
      }

      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      var jsonResponse = json.decode(responseData);

      if (response.statusCode == 201) {
        return {'success': true, 'message': 'Cảm ơn bạn đã đánh giá!'};
      } else {
        // Hứng lỗi từ Backend (Ví dụ: Lỗi chưa mua hàng)
        return {
          'success': false,
          'message': jsonResponse['detail'] ?? 'Có lỗi xảy ra',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Lỗi kết nối mạng!'};
    }
  }

  // Hàm Xóa đánh giá
  Future<bool> deleteReview(String reviewId) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString(
        'user_token',
      ); // Đổi thành key token thật của bạn (ví dụ: 'auth_token')

      if (token == null) return false;

      final response = await http.delete(
        Uri.parse('${ApiConstants.review}$reviewId/'),
        headers: {'Authorization': 'Token $token'},
      );

      // HTTP 204 (No Content) nghĩa là xóa thành công trên Backend
      return response.statusCode == 204;
    } catch (e) {
      print('Lỗi deleteReview: $e');
      return false;
    }
  }
}
