class Review {
  final String id;
  final String userId;
  final String userName;
  final String productId;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final String userAvatar;
  final String variant;
  final List<String> images;
  final String productName;
  final String productImage;

  Review({
    required this.id,
    required this.userId,
    required this.userName,
    required this.productId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.userAvatar,
    required this.variant,
    required this.images,
    this.productName = '',
    this.productImage = '',
  });

  // 👉 HÀM ĐỌC JSON TỪ BACKEND
  factory Review.fromJson(Map<String, dynamic> json) {
    // 1. Xử lý ảnh Avatar an toàn (Chống lỗi mạng)
    String rawAvatar = json['user_avatar'] ?? '';
    String finalAvatar = '';
    if (rawAvatar.isNotEmpty) {
      finalAvatar = Uri.encodeFull(Uri.decodeFull(rawAvatar));
    } else {
      finalAvatar =
          "https://ui-avatars.com/api/?name=${json['user_name'] ?? 'U'}&background=random";
    }

    // 2. Xử lý List ảnh đính kèm an toàn
    List<String> parsedImages = [];
    if (json['images'] != null) {
      for (var img in json['images']) {
        parsedImages.add(Uri.encodeFull(Uri.decodeFull(img.toString())));
      }
    }

    return Review(
      // Ép kiểu ID từ Int (Backend) sang String (App bạn)
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      userName: json['user_name'] ?? 'Khách hàng',
      productId: json['product_id']?.toString() ?? '',
      rating: double.tryParse(json['rating']?.toString() ?? '5') ?? 5.0,

      // Hứng 'content' từ Django và gán vào 'comment' của bạn
      comment: json['content'] ?? json['comment'] ?? '',

      // Gán ngày tháng
      createdAt:
          json['created_at'] != null
              ? DateTime.parse(json['created_at'])
              : DateTime.now(),

      // Gán 3 biến mới
      variant: json['variant'] ?? '',
      userAvatar: finalAvatar,
      images: parsedImages,
      productName: json['product_name'] ?? '',
      productImage: json['product_image'] ?? '',
    );
  }

  // Giữ lại hàm toMap của bạn nếu bạn dùng cho việc đẩy dữ liệu nội bộ
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'productId': productId,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt,
    };
  }
}
