import 'package:e_commerce/utils/helpers.dart';

// 👉 HÀM PHÂN LOẠI TUYỆT ĐỐI DỰA TRÊN TÊN FILE
String resolveCloudinaryUrl(String raw) {
  if (raw.isEmpty) return '';

  // 1. Cắt lấy TÊN FILE GỐC, vứt bỏ toàn bộ đường dẫn sai lệch do Backend tự chèn
  String decodedRaw = Uri.decodeFull(raw);
  String fileName = decodedRaw.split('/').last;
  if (fileName.contains('?')) {
    fileName = fileName.split('?').first; // Bỏ tham số nếu có
  }

  // 2. NẾU LÀ ẢNH MỚI (Được tạo ra với tiền tố product_img_)
  // -> Nằm trong thư mục media/products/
  if (fileName.startsWith('product_img_')) {
    if (!fileName.contains('.')) {
      fileName = '$fileName.jpg'; // Bù đuôi nếu thiếu
    }
    return Uri.encodeFull(
      'https://res.cloudinary.com/ditenqkxk/image/upload/media/products/$fileName',
    );
  }

  // 3. NẾU LÀ ẢNH CŨ
  // -> Nằm ở thư mục gốc (ROOT), cần đổi khoảng trắng thành '_'
  int dotIndex = fileName.lastIndexOf('.');
  String namePart = fileName;
  String extPart = '.jpg'; // Mặc định ảnh cũ là jpg

  if (dotIndex != -1) {
    namePart = fileName.substring(0, dotIndex);
    extPart = fileName.substring(dotIndex).toLowerCase();
  }

  // Sửa lỗi sai đuôi file cho một số sản phẩm cũ đặc biệt (như Tai nghe, Combo hàu)
  if (namePart.contains('Tai nghe Bluetooth') ||
      namePart.contains('Tai_nghe_Bluetooth') ||
      namePart.contains('Combo Dụng cụ') ||
      namePart.contains('Combo_Dụng_cụ')) {
    extPart = '.png';
  }

  // Chuẩn hóa tên: Xóa ngoặc, đổi khoảng trắng thành _
  namePart = namePart.replaceAll(RegExp(r'[(),]'), '');
  namePart = namePart.replaceAll(' ', '_').replaceAll('-', '_');
  namePart = namePart.replaceAll(
    RegExp(r'_{2,}'),
    '_',
  ); // Gộp nhiều dấu _ thành 1

  if (!['.jpg', '.png', '.jpeg', '.webp'].contains(extPart)) {
    extPart = '.jpg';
  }

  fileName = namePart + extPart;

  // Link trỏ thẳng vào ROOT của Cloudinary
  return Uri.encodeFull(
    'https://res.cloudinary.com/ditenqkxk/image/upload/$fileName',
  );
}

class Product {
  final String id;
  final String storeId;
  final String storeName;
  final String storeAddress;
  final String storeAvatar;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> image;
  final int stock;
  final int soldCount;
  final int discount;
  final double rating;
  final int reviewCount;
  final DateTime createdAt;
  final List<String> tags;
  final Map<String, String> specifications;
  final Map<String, List<String>>? attributes;
  final List<ProductVariant> variants;
  final List<dynamic> variantDetails;
  final List<dynamic> ratingBreakdown;

  Product({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.storeAddress,
    required this.storeAvatar,
    this.soldCount = 0,
    this.discount = 0,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.image,
    required this.stock,
    this.rating = 0.0,
    this.reviewCount = 0,
    required this.createdAt,
    required this.tags,
    required this.specifications,
    this.attributes,
    this.variants = const [],
    this.variantDetails = const [],
    this.ratingBreakdown = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    List<String> processedImages = [];

    // Xử lý danh sách ảnh sản phẩm
    if (json['image'] != null) {
      if (json['image'] is List) {
        for (var item in json['image']) {
          processedImages.add(resolveCloudinaryUrl(item.toString()));
        }
      } else {
        processedImages.add(resolveCloudinaryUrl(json['image'].toString()));
      }
    }

    // Xử lý Attributes
    Map<String, List<String>>? parsedAttributes;
    if (json['attributes'] != null && json['attributes'] is Map) {
      parsedAttributes = {};
      final Map<String, dynamic> attrs = json['attributes'];
      attrs.forEach((key, value) {
        if (value is List) {
          parsedAttributes![key] = value.map((e) => e.toString()).toList();
        }
      });
    }

    // Xử lý Variants
    List<ProductVariant> parsedVariants = [];
    if (json['variants_detail'] != null && json['variants_detail'] is List) {
      parsedVariants =
          (json['variants_detail'] as List)
              .map((v) => ProductVariant.fromJson(v))
              .toList();
    }

    // 👉 Xử lý Store Avatar (Dùng Helper để không bị lỗi như ảnh chụp của bạn)
    String rawStoreAvatar = json['store_avatar'] ?? '';
    String finalStoreAvatar = '';
    if (rawStoreAvatar.isNotEmpty) {
      finalStoreAvatar = Helpers.getCloudinaryAvatar(rawStoreAvatar);
    }

    // Xử lý Rating Breakdown
    List<dynamic> parsedBreakdown =
        json['rating_breakdown'] ??
        [
          {'stars': 5, 'count': 0, 'percentage': 0.0},
          {'stars': 4, 'count': 0, 'percentage': 0.0},
          {'stars': 3, 'count': 0, 'percentage': 0.0},
          {'stars': 2, 'count': 0, 'percentage': 0.0},
          {'stars': 1, 'count': 0, 'percentage': 0.0},
        ];

    return Product(
      id: json['id'].toString(),
      storeId: json['store_id']?.toString() ?? '',
      storeName: json['store_name'] ?? 'Cửa hàng',
      storeAddress: json['store_address'] ?? '',
      storeAvatar: finalStoreAvatar,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      category: json['category']?.toString() ?? json['category_name'] ?? '',
      image: processedImages,
      stock: json['stock'] ?? 0,
      discount: json['discount'] ?? 0,
      soldCount: json['sold_count'] ?? 0,
      rating: double.tryParse(json['rating'].toString()) ?? 0.0,
      reviewCount: json['review_count'] ?? 0,
      createdAt:
          json['created_at'] != null
              ? DateTime.parse(json['created_at'])
              : DateTime.now(),
      tags: [],
      specifications: {},
      attributes: parsedAttributes ?? {},
      variants: parsedVariants,
      variantDetails: json['variants_detail'] ?? [],
      ratingBreakdown: parsedBreakdown,
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'price': price, 'stock': stock};
  }
}

class ProductVariant {
  final int id;
  final double price;
  final int stock;
  final Map<String, String> attributes;
  final String? image;

  ProductVariant({
    required this.id,
    required this.price,
    required this.stock,
    required this.attributes,
    this.image,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    Map<String, String> parsedAttrs = {};
    if (json['attributes'] != null) {
      json['attributes'].forEach((key, value) {
        parsedAttrs[key] = value.toString();
      });
    }

    String rawVariantImage = json['image']?.toString() ?? '';
    String cleanVariantImage = '';
    if (rawVariantImage.isNotEmpty) {
      // Dùng chung hàm xử lý của Product cho nhất quán
      cleanVariantImage = resolveCloudinaryUrl(rawVariantImage);
    }

    return ProductVariant(
      id: json['id'] ?? 0,
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      stock: json['stock'] ?? 0,
      attributes: parsedAttrs,
      image: cleanVariantImage,
    );
  }
}
