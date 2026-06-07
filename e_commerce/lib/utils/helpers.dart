import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Helpers {
  static void showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static String formatPrice(double price) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return formatter.format(price);
  }

  static String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  static String formatMessageTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  static String truncate(String text, {int length = 50}) {
    if (text.length <= length) return text;
    return '${text.substring(0, length)}...';
  }

  static Future<void> showLoadingDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Đang xử lý...'),
            ],
          ),
        );
      },
    );
  }

  static String getCloudinaryAvatar(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';

    // 1. Gọt bỏ mã phiên bản cũ nếu hệ thống tự chèn
    String current = rawPath.replaceAll('/v1/', '/');

    // 2. Tách lấy tên file gốc ở cuối cùng
    String fileName = current.split('/').last;

    // 3. Giải mã URL chuỗi % nếu có
    try {
      fileName = Uri.decodeFull(fileName);
    } catch (_) {}

    // 4. Đồng bộ tất cả khoảng trắng và dấu gạch ngang thành dấu gạch dưới (_) cho khớp Cloudinary
    fileName = fileName.replaceAll(' ', '_').replaceAll('-', '_');
    fileName = fileName.replaceAll(RegExp(r'_{2,}'), '_');

    // 5. Ép đuôi định dạng chuẩn cho ảnh
    if (!fileName.toLowerCase().endsWith('.jpg') &&
        !fileName.toLowerCase().endsWith('.png') &&
        !fileName.toLowerCase().endsWith('.jpeg') &&
        !fileName.toLowerCase().endsWith('.webp')) {
      fileName = '$fileName.jpg';
    }

    String lowerFileName = fileName.toLowerCase();

    // 6. 👉 CHỐT CHẶN PHÂN LOẠI TUYỆT ĐỐI (EXACT MATCH):
    // Chỉ ép về Root nếu là chính xác file gốc ban đầu.
    if (lowerFileName ==
            'nhung_loai_hoa_dep_nhat_hoa_cam_tu_cau_55ff3687eeb64e92bd678735ef94a48b.jpg' ||
        lowerFileName == 'art_h_store.jpg') {
      return 'https://res.cloudinary.com/ditenqkxk/image/upload/v1780332850/$fileName';
    }

    // 💡 NẾU LÀ ẢNH MỚI ĐỔI (Kể cả trùng tên gốc nhưng có đuôi ngẫu nhiên như _mfeunh):
    // Tự động đưa vào chính xác cây thư mục vật lý trên Cloudinary của bạn
    if (current.contains('stores')) {
      return 'https://res.cloudinary.com/ditenqkxk/image/upload/media/avatars/stores/$fileName';
    } else {
      return 'https://res.cloudinary.com/ditenqkxk/image/upload/media/avatars/users/$fileName';
    }
  }

  static String getCloudinaryUrl(String? originalUrl) {
    if (originalUrl == null || originalUrl.isEmpty) return '';

    // NẾU LÀ URL ĐÃ ĐẦY ĐỦ (CÓ HTTP), TRẢ VỀ LUÔN - KHÔNG XỬ LÝ THÊM
    if (originalUrl.startsWith('http')) {
      return originalUrl;
    }

    // Trường hợp dự phòng nếu lỡ có đường dẫn cộc lốc
    String path =
        originalUrl.startsWith('/') ? originalUrl.substring(1) : originalUrl;
    return 'https://res.cloudinary.com/ditenqkxk/image/upload/$path';
  }
}
