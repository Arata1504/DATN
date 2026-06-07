import 'dart:convert';
import 'package:e_commerce/utils/api_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:e_commerce/models/cart.dart';
import 'package:e_commerce/models/product.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' show cos, sqrt, asin;

class CartService with ChangeNotifier {
  // Dùng Map để quản lý cho dễ (Key là productId)
  final Map<String, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();

  bool isLoading = false;

  double calculateTotalForItems(List<CartItem> itemsToCalculate) {
    return itemsToCalculate.fold(
      0,
      (sum, item) => sum + (item.price * item.quantity),
    );
  }

  // 1. Tính toán chi phí
  double get subtotal => calculateTotalForItems(items);

  double _shippingFee = 0.0;

  // Getter lấy phí ship
  double get shippingFee => _shippingFee;

  // HÀM 1: Tính khoảng cách (Công thức Haversine)
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    var p = 0.017453292519943295; // Math.PI / 180
    var a =
        0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // Trả về số Kilomet (Km)
  }

  // HÀM 2: Gọi API lấy tọa độ và tính tiền
  Future<void> calculateShippingFeeForItems(
    String userAddr,
    List<CartItem> selectedItems,
  ) async {
    if (selectedItems.isEmpty) {
      _shippingFee = 0.0;
      notifyListeners();
      return;
    }

    // Nhóm theo TÊN cửa hàng để đếm chính xác số lượng shop
    final storeGroups = <String, String>{};
    for (var item in selectedItems) {
      storeGroups[item.storeName] = item.storeAddress;
    }

    try {
      if (userAddr.isEmpty || userAddr == "Chưa có địa chỉ") {
        _shippingFee = storeGroups.length * 30000.0;
        notifyListeners();
        return;
      }

      final userCoords = await _getCoordinates(userAddr);
      if (userCoords == null) {
        throw Exception("Không tìm thấy tọa độ khách");
      }

      double totalFee = 0.0;

      for (var entry in storeGroups.entries) {
        String storeName = entry.key;
        String storeAddr = entry.value;

        if (storeAddr.trim().isEmpty) {
          totalFee += 30000.0;
          continue;
        }

        final storeCoords = await _getCoordinates(storeAddr);
        if (storeCoords != null) {
          double distanceKm = _calculateDistance(
            storeCoords['lat']!,
            storeCoords['lon']!,
            userCoords['lat']!,
            userCoords['lon']!,
          );

          double storeFee =
              distanceKm <= 3 ? 15000.0 : 15000.0 + ((distanceKm - 3) * 5000.0);
          totalFee += storeFee;
        } else {
          totalFee += 30000.0;
        }
      }

      _shippingFee = totalFee;
      notifyListeners();
    } catch (e) {
      print("❌ Lỗi ngoại lệ: $e");
      _shippingFee = storeGroups.length * 30000.0;
      notifyListeners();
    }
  }
  // Hàm phụ để lấy tọa độ từ địa chỉ bất kỳ

  final Map<String, Map<String, double>> _coordinateCache = {};

  Future<Map<String, double>?> _getCoordinates(String address) async {
    if (_coordinateCache.containsKey(address)) {
      return _coordinateCache[address];
    }

    final query = Uri.encodeComponent(address);
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=1',
    );

    try {
      final response = await http.get(
        url,
        headers: {'User-Agent': 'ECommerceApp_StudentProject'},
      );

      // Bước 2: BẮT BUỘC phải kiểm tra mã 200 (Thành công) mới được dịch JSON
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data.isNotEmpty) {
          final coords = {
            'lat': double.parse(data[0]['lat']),
            'lon': double.parse(data[0]['lon']),
          };

          _coordinateCache[address] = coords;
          return coords;
        }
      }
    } catch (e) {
      print("❌ Lỗi hàm lấy tọa độ: $e");
    }
    return null;
  }

  double get total => subtotal + shippingFee;

  // 2. Thêm sản phẩm (Dùng cho nút "Thêm vào giỏ" ở trang chi tiết)
  Future<void> addItem(
    Product product, {
    int quantity = 1,
    required String variant,
  }) async {
    String cartKey =
        '${product.id}-$variant'; // Key kết hợp productId và variant

    if (_items.containsKey(cartKey)) {
      // Nếu đã có -> Tăng số lượng
      _items.update(
        cartKey,
        (existingItem) => CartItem(
          id: existingItem.id,
          storeId: existingItem.storeId,
          storeName: existingItem.storeName,
          storeAddress: existingItem.storeAddress,
          productId: existingItem.productId,
          productName: existingItem.productName,
          price: existingItem.price,
          quantity: existingItem.quantity + quantity,
          imageUrl: existingItem.imageUrl,
          variant: existingItem.variant,
        ),
      );
    } else {
      // Nếu chưa có -> Tạo mới
      _items.putIfAbsent(
        cartKey,
        () => CartItem(
          id: cartKey,
          storeId: product.storeId,
          storeName: product.storeName,
          storeAddress: product.storeAddress,
          productId: product.id.toString(),
          productName: product.name,
          price: product.price,
          quantity: quantity,
          imageUrl: product.image.isNotEmpty ? product.image[0] : '',
          variant: variant,
        ),
      );
    }
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');

    try {
      final response = await http.post(
        Uri.parse(ApiConstants.cart), // Đảm bảo bạn đã khai báo link api/cart/
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'product_id': int.parse(
            product.id.toString(),
          ), // Ép về số nguyên cho Django
          'quantity': quantity,
          'variant': variant,
        }),
      );
    } catch (e) {
      print("❌ Lỗi kết nối mạng: $e");
    }
  }

  // 3. Tăng số lượng
  Future<void> increaseQuantity(String cartKey) async {
    if (!_items.containsKey(cartKey)) return;

    final item = _items[cartKey]!;

    _items.update(
      cartKey,
      (existing) => existing.copyWith(quantity: existing.quantity + 1),
    );
    notifyListeners();

    await _updateQuantityOnServer(item.productId, item.variant, 1);
  }

  // 4. Giảm số lượng
  Future<void> decreaseQuantity(String cartKey) async {
    if (!_items.containsKey(cartKey)) return;

    final item = _items[cartKey]!;

    if (item.quantity > 1) {
      _items.update(
        cartKey,
        (existing) => existing.copyWith(quantity: existing.quantity - 1),
      );
      notifyListeners();

      await _updateQuantityOnServer(item.productId, item.variant, -1);
    } else {
      await removeItem(cartKey);
    }
  }

  // HÀM HỖ TRỢ: BẮN API TĂNG/GIẢM LÊN SERVER
  Future<void> _updateQuantityOnServer(
    String productId,
    String variant,
    int quantityChange,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');
    if (token == null) return;

    try {
      await http.post(
        Uri.parse(ApiConstants.cart),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({
          'product_id': int.parse(productId),
          'quantity': quantityChange,
          'variant': variant,
        }),
      );
    } catch (e) {
      print("Lỗi update số lượng: $e");
    }
  }

  // 5. Xóa hẳn sản phẩm (Nút thùng rác)
  Future<void> removeItem(String cartKey) async {
    if (!_items.containsKey(cartKey)) return;

    final realDatabaseId = _items[cartKey]!.id;

    _items.remove(cartKey);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');
    if (token == null) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConstants.cart}$realDatabaseId/'),
        headers: {'Authorization': 'Token $token'},
      );

      if (response.statusCode != 204) {
        print("Lỗi xóa từ server: ${response.body}");
      }
    } catch (e) {
      print("Lỗi kết nối khi xóa: $e");
    }
  }

  // 6. Xóa sạch giỏ
  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  // HÀM TẢI GIỎ HÀNG TỪ DJANGO VỀ
  Future<void> fetchCartFromServer() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse(ApiConstants.cart),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        // Đổi chuỗi JSON từ Server thành danh sách dữ liệu
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));

        _items.clear(); // Xóa giỏ hàng cũ trên máy đi

        // Đưa từng món hàng từ Server vào lại App
        for (var itemData in data) {
          final item = CartItem.fromJson(itemData);
          // Tạo key giống hệt lúc lưu
          _items['${item.productId}-${item.variant}'] = item;
        }
        notifyListeners(); // Báo cho màn hình cập nhật lại
      }
    } catch (e) {
      print("Lỗi tải giỏ hàng từ server: $e");
    }
  }

  // 👉 HÀM MỚI: Chỉ xóa những món đã đặt hàng thành công
  Future<void> removeOrderedItems(List<CartItem> orderedItems) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token');

    if (token == null) return;

    for (var item in orderedItems) {
      try {
        // 1. Gọi API xóa món hàng này trên Server Django
        // Lưu ý: item.id là ID của bản ghi CartItem trong database
        final response = await http.delete(
          Uri.parse('${ApiConstants.cart}${item.id}/'),
          headers: {'Authorization': 'Token $token'},
        );

        if (response.statusCode == 204 || response.statusCode == 200) {
          // 2. Xóa khỏi Map _items cục bộ trong Flutter
          // Key của bạn thường là "productId-variant"
          _items.remove('${item.productId}-${item.variant}');
          print("🗑️ Đã xóa món ${item.productName} khỏi giỏ hàng");
        }
      } catch (e) {
        print("❌ Lỗi khi xóa món ${item.id}: $e");
      }
    }

    // 3. Thông báo cho các widget đang lắng nghe (như Badge giỏ hàng) cập nhật lại số lượng
    notifyListeners();
  }

  Future<bool> updateCartItemVariant(
    String cartItemId,
    String newVariant,
    String newQuantity,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      if (token == null) return false;

      final url = Uri.parse('${ApiConstants.cart}$cartItemId/');
      final response = await http.patch(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'variant': newVariant, 'quantity': newQuantity}),
      );

      if (response.statusCode == 200) {
        // Nếu Server báo OK -> Tải lại toàn bộ Giỏ hàng để cập nhật Giá, Ảnh và Chữ mới
        await fetchCartFromServer();
        return true;
      }
    } catch (e) {
      print("Lỗi update biến thể giỏ hàng: $e");
    }
    return false;
  }
}
