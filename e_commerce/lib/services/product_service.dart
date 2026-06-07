import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/utils/api_constants.dart';

class ProductService with ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // 2. Hàm để bật/tắt trạng thái tải
  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners(); // Báo cho main.dart biết để khóa/mở khóa tab
  }

  // 1. Lấy tất cả sản phẩm (Cho trang chủ)
  Future<List<Product>> fetchProducts({
    String searchQuery = '',
    String? sortBy,
    double? minPrice,
    double? maxPrice,
    required int page,
    int? categoryId,
  }) async {
    try {
      // 1. Tạo Map chứa các tham số (Dart tự lo dấu ? và &)
      Map<String, String> queryParams = {'page': page.toString()};

      if (searchQuery.isNotEmpty) {
        queryParams['search'] = searchQuery.trim();
      }
      if (sortBy != null && sortBy.isNotEmpty) {
        queryParams['sort'] = sortBy;
      }
      if (minPrice != null) {
        queryParams['min_price'] = minPrice.toString();
      }
      if (maxPrice != null) {
        queryParams['max_price'] = maxPrice.toString();
      }
      if (categoryId != null) {
        queryParams['category'] = categoryId.toString();
      }

      // 2. Tạo URL chuẩn bằng Uri
      final uri = Uri.parse(
        ApiConstants.products,
      ).replace(queryParameters: queryParams);

      // 3. Gọi API duy nhất 1 lần
      final response = await http.get(
        uri,
        headers: {'Accept': 'application/json; charset=utf-8'},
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

        return dataList.map((json) => Product.fromJson(json)).toList();
      } else if (response.statusCode == 404) {
        return [];
      } else {
        throw Exception('Không tải được danh sách sản phẩm');
      }
    } catch (e) {
      print('❌ Lỗi fetchProducts: $e');
      return [];
    }
  }

  // Chỉ lấy sản phẩm của shop mình
  Future<List<Product>> fetchMyStoreProducts(String token) async {
    List<Product> allProducts = [];
    // Link bắt đầu (Trang 1)
    String? nextUrl = '${ApiConstants.products}?my_store=true';

    try {
      // Chạy vòng lặp cho đến khi nextUrl bị null (nghĩa là đã lấy hết các trang)
      while (nextUrl != null) {
        final url = Uri.parse(nextUrl);
        final response = await http.get(
          url,
          headers: {'Authorization': 'Token $token'},
        );

        if (response.statusCode == 200) {
          final decodedData = json.decode(utf8.decode(response.bodyBytes));

          if (decodedData is Map<String, dynamic> &&
              decodedData.containsKey('results')) {
            List<dynamic> dataList = decodedData['results'];
            allProducts.addAll(dataList.map((json) => Product.fromJson(json)));

            // 👉 SỬA TẠI ĐÂY: Lấy link trang tiếp theo và ép thành HTTPS
            String? rawNextUrl = decodedData['next'];
            if (rawNextUrl != null && rawNextUrl.startsWith('http://')) {
              nextUrl = rawNextUrl.replaceFirst('http://', 'https://');
            } else {
              nextUrl = rawNextUrl;
            }
          } else if (decodedData is List) {
            allProducts.addAll(
              decodedData.map((json) => Product.fromJson(json)),
            );
            nextUrl = null;
          } else {
            nextUrl = null;
          }
        } else {
          throw Exception('Lỗi Server: ${response.statusCode}');
        }
      }

      return allProducts;
    } catch (e) {
      throw Exception('Lỗi kết nối: $e');
    }
  }

  // 2. Lấy chi tiết 1 sản phẩm
  Future<Product?> getProductById(String id) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.products}$id/'),
      );
      if (response.statusCode == 200) {
        return Product.fromJson(json.decode(utf8.decode(response.bodyBytes)));
      }
    } catch (e) {
      print('Lỗi getProductById: $e');
    }
    return null;
  }

  // ─── HÀM THÊM SẢN PHẨM MỚI ───
  Future<void> addProduct(
    Product product,
    String token, {
    required List<Map<String, dynamic>> variants,
  }) async {
    final uri = Uri.parse(ApiConstants.products);

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Token $token';

    // 👉 CHÍNH LÀ DÒNG NÀY: Bắt buộc gửi ID cửa hàng lên cho Django
    request.fields['store'] = product.storeId.toString();

    // Đóng gói các thông tin còn lại
    request.fields['name'] = product.name;
    request.fields['description'] = product.description;
    request.fields['price'] = product.price.toString();
    request.fields['stock'] = product.stock.toString();
    request.fields['discount'] = product.discount.toString();
    request.fields['category'] = product.category;

    if (variants.isNotEmpty) {
      request.fields['variants'] = json.encode(variants);

      // 👉 ĐÍNH KÈM ẢNH CỦA TỪNG BIẾN THỂ (NẾU CÓ)
      for (int i = 0; i < variants.length; i++) {
        String? vImagePath = variants[i]['image_path'];

        // Chỉ upload nếu có ảnh và là ảnh mới chọn từ máy (không phải link http cũ)
        if (vImagePath != null &&
            !vImagePath.startsWith('http') &&
            !vImagePath.startsWith('/media/')) {
          final xfile = XFile(vImagePath);
          final bytes = await xfile.readAsBytes();

          request.files.add(
            http.MultipartFile.fromBytes(
              'variant_image_$i', // Đặt tên file theo số thứ tự (index) của biến thể
              bytes,
              filename: 'variant_img_$i.jpg',
            ),
          );
        }
      }
    }

    // Xử lý hình ảnh (Tương thích cả Web lẫn Mobile)
    for (var imagePath in product.image) {
      bool isNewFile =
          !imagePath.startsWith('http') && !imagePath.startsWith('/media/');

      if (isNewFile) {
        final xfile = XFile(imagePath);
        final bytes = await xfile.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: xfile.name.isNotEmpty ? xfile.name : 'product_img.jpg',
          ),
        );
      }
    }

    final response = await request.send();

    if (response.statusCode != 200 && response.statusCode != 201) {
      final respStr = await response.stream.bytesToString();
      throw Exception('Lỗi tạo sản phẩm: $respStr');
    }
  }

  // ─── HÀM CẬP NHẬT SẢN PHẨM (SỬA) ───
  Future<void> updateProduct(
    Product product,
    String token, {
    required List<Map<String, dynamic>> variants,
  }) async {
    // Lưu ý: Sửa lại URL API cho đúng
    final uri = Uri.parse('${ApiConstants.products}${product.id}/');

    final request = http.MultipartRequest('PATCH', uri);
    request.headers['Authorization'] = 'Token $token';
    request.fields['store'] = product.storeId.toString();
    request.fields['name'] = product.name;
    request.fields['description'] = product.description;
    request.fields['price'] = product.price.toString();
    request.fields['stock'] = product.stock.toString();
    request.fields['discount'] = product.discount.toString();
    request.fields['category'] = product.category;

    if (variants.isNotEmpty) {
      request.fields['variants'] = json.encode(variants);

      // 👉 ĐÍNH KÈM ẢNH CỦA TỪNG BIẾN THỂ (NẾU CÓ)
      for (int i = 0; i < variants.length; i++) {
        String? vImagePath = variants[i]['image_path'];

        // Chỉ upload nếu có ảnh và là ảnh mới chọn từ máy (không phải link http cũ)
        if (vImagePath != null &&
            !vImagePath.startsWith('http') &&
            !vImagePath.startsWith('/media/')) {
          final xfile = XFile(vImagePath);
          final bytes = await xfile.readAsBytes();

          request.files.add(
            http.MultipartFile.fromBytes(
              'variant_image_$i', // Đặt tên file theo số thứ tự (index) của biến thể
              bytes,
              filename: 'variant_img_$i.jpg',
            ),
          );
        }
      }
    }

    List<String> keptImagesUrls = [];

    for (var imagePath in product.image) {
      // 1. Kiểm tra xem có phải là ảnh từ server không
      if (imagePath.startsWith('http') || imagePath.startsWith('/media/')) {
        keptImagesUrls.add(imagePath);
      } else {
        final xfile = XFile(imagePath);
        final bytes = await xfile.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: xfile.name.isNotEmpty ? xfile.name : 'product_img.jpg',
          ),
        );
      }
    }
    if (keptImagesUrls.isNotEmpty) {
      request.fields['kept_images'] = json.encode(keptImagesUrls);
    } else {
      request.fields['kept_images'] = '[]';
    }

    final response = await request.send();
    if (response.statusCode != 200) {
      final respStr = await response.stream.bytesToString();
      throw Exception('Lỗi cập nhật sản phẩm: $respStr');
    }
  }

  Future<void> deleteProduct(String productId, String token) async {
    String baseUrl = ApiConstants.products;
    if (!baseUrl.endsWith('/')) baseUrl += '/';
    final uri = Uri.parse('$baseUrl$productId/');

    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Token $token',
      },
    );

    // Django REST Framework thường trả về mã 204 (No Content) khi xóa thành công
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw Exception('Lỗi xóa sản phẩm: ${response.body}');
    }
  }
}
