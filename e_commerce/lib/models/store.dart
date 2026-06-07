import 'package:e_commerce/utils/api_constants.dart';

class Store {
  final String id;
  final String ownerId;
  final String storeName;
  final String? description;
  final String? address;
  final String? avatarUrl;

  // 2. THỐNG KÊ KINH DOANH
  final double rating;
  final int totalSales;

  // 3. THÔNG TIN TÀI CHÍNH & THUẾ (Có thể Null nếu shop chưa cập nhật)
  final String? taxCode;
  final String? taxType;
  final String? bankName;
  final String? bankAccount;

  // 4. HỒ SƠ KIỂM DUYỆT (eKYC)
  final String? frontIdImage;
  final String? backIdImage;
  final String? businessLicense;

  // 5. TRẠNG THÁI HOẠT ĐỘNG
  final String verificationStatus; // 'pending', 'verified', 'rejected'
  final bool isActive;

  // 6. THỜI GIAN
  final DateTime createdAt;

  Store({
    required this.id,
    required this.ownerId,
    required this.storeName,
    this.description,
    this.address,
    this.avatarUrl,
    required this.rating,
    required this.totalSales,
    this.taxCode,
    this.taxType,
    this.bankName,
    this.bankAccount,
    this.frontIdImage,
    this.backIdImage,
    this.businessLicense,
    this.verificationStatus = 'pending',
    this.isActive = true,
    required this.createdAt,
  });

  // Chuyển đổi từ JSON (Backend) sang Object
  factory Store.fromMap(Map<String, dynamic> map) {
    String? rawAvatar = map['avatar_url'] ?? map['avatarUrl'] ?? map['avatar'];
    String? finalAvatarUrl;

    // 👉 2. Xử lý bổ sung 'http://...' nếu bị thiếu (giống hệt cách làm của Product)
    if (rawAvatar != null && rawAvatar.isNotEmpty) {
      if (rawAvatar.startsWith('http')) {
        finalAvatarUrl = rawAvatar;
      } else {
        String cleanPath =
            rawAvatar.startsWith('/') ? rawAvatar.substring(1) : rawAvatar;

        // 2. 👉 KIỂM TRA QUAN TRỌNG: Nếu thiếu thư mục 'media/', tự động chèn vào
        if (!cleanPath.startsWith('media/')) {
          cleanPath = 'media/$cleanPath';
        }

        // 3. Lấy baseUrl và đảm bảo luôn có dấu '/' ở cuối
        String baseUrl = ApiConstants.mediaUrl;
        if (!baseUrl.endsWith('/')) baseUrl += '/';

        // 4. Ghép nối và mã hóa khoảng trắng (thành %20)
        String fullPath = '$baseUrl$cleanPath';
        finalAvatarUrl = Uri.encodeFull(fullPath);
      }
    }
    return Store(
      id: map['id']?.toString() ?? '',
      // Dựa vào JSON, Django đang trả về 'owner' thay vì 'owner_id'
      ownerId: map['owner']?.toString() ?? map['owner_id']?.toString() ?? '',
      storeName:
          map['store_name'] ?? map['name'] ?? map['storeName'] ?? 'Cửa hàng',
      description: map['description'],
      address: map['address'],
      avatarUrl: finalAvatarUrl,

      rating: double.tryParse(map['rating']?.toString() ?? '0') ?? 0.0,
      totalSales:
          int.tryParse(
            map['total_sales']?.toString() ??
                map['totalSales']?.toString() ??
                '0',
          ) ??
          0,

      taxCode: map['tax_code'] ?? map['taxCode'],
      taxType: map['tax_type'] ?? map['taxType'],
      bankName: map['bank_name'] ?? map['bankName'],
      bankAccount: map['bank_account'] ?? map['bankAccount'],
      frontIdImage: map['front_id_image'] ?? map['frontIdImage'],
      backIdImage: map['back_id_image'] ?? map['backIdImage'],
      businessLicense: map['business_license'] ?? map['businessLicense'],
      verificationStatus:
          map['verification_status'] ?? map['verificationStatus'] ?? 'pending',
      isActive: map['is_active'] ?? map['isActive'] ?? true,

      createdAt:
          map['created_at'] != null
              ? DateTime.tryParse(map['created_at'].toString()) ??
                  DateTime.now()
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'storeName': storeName,
      'address': address,
      'description': description,
      'avatarUrl': avatarUrl,
      'frontIdImage': frontIdImage,
      'backIdImage': backIdImage,
      'businessLicense': businessLicense,
      'taxCode': taxCode,
      'taxType': taxType,
      'bankName': bankName,
      'bankAccount': bankAccount,
      'rating': rating,
      'totalSales': totalSales,
      'isActive': isActive,
      'verificationStatus': verificationStatus,
      'createdAt': createdAt,
    };
  }

  String get displayName => storeName;
}
