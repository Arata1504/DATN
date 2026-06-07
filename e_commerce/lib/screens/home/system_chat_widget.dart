import 'dart:convert';
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/screens/home/product_detail_screen.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class SystemChatWidget extends StatefulWidget {
  final VoidCallback onClose; // Hàm được gọi khi bấm nút X để tắt chat

  const SystemChatWidget({super.key, required this.onClose});

  @override
  State<SystemChatWidget> createState() => _SystemChatWidgetState();
}

class _SystemChatWidgetState extends State<SystemChatWidget> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [
    {
      'isUser': false,
      'text':
          'Xin chào! Tôi là Trợ lý ảo E-Com. Tôi có thể giúp gì cho bạn hôm nay?',
    },
  ];

  bool _isTyping = false;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    // 1. TẠO CUỐN NHẬT KÝ (Gom TOÀN BỘ tin nhắn từ lúc bắt đầu chat)
    List<Map<String, String>> fullHistory = [];
    for (var msg in _messages) {
      fullHistory.add({
        'role': msg['isUser'] == true ? 'user' : 'model',
        'content': msg['text'],
      });
    }

    // 2. LẤY CÂU GẦN NHẤT ĐỂ HỖ TRỢ DATABASE (Chỉ lấy đúng 1 câu)
    String previousUserMessage = "";
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i]['isUser'] == true) {
        previousUserMessage = _messages[i]['text'];
        break;
      }
    }

    // Hiển thị tin nhắn lên màn hình
    setState(() {
      _messages.add({'isUser': true, 'text': text});
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    try {
      final url = Uri.parse(
        'https://ecomhub-6vca.onrender.com/api/chat/system-bot/',
      );
      final authService = Provider.of<AuthService>(context, listen: false);
      final token = authService.token;

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        // 👉 GỬI CẢ 3 THÔNG TIN LÊN BACKEND:
        body: jsonEncode({
          'message': text,
          'previous_message': previousUserMessage,
          'full_history': fullHistory, // Gửi trí nhớ vô hạn
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _messages.add({
            'isUser': false,
            'text': data['reply'],
            'products': data['products'] ?? [],
          });
        });
      } else {
        final errorData = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _messages.add({
            'isUser': false,
            'text':
                errorData["error"] ?? 'Dạ, máy chủ đang bận, bạn đợi chút nhé!',
          });
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({'isUser': false, 'text': 'Lỗi kết nối mạng!'});
      });
    } finally {
      setState(() {
        _isTyping = false;
      });
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Thay vì Scaffold, ta dùng Material + Container để tạo thẻ nổi
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 350, // Chiều rộng cố định của khung chat
        height: 500, // Chiều cao cố định
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // 1. HEADER (Thanh tiêu đề màu cam có nút X)
              Container(
                color: Colors.orange.shade700,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.smart_toy_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'AI Assistant',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: widget.onClose, // Đóng khung chat khi bấm
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),

              // 2. KHU VỰC HIỂN THỊ TIN NHẮN
              Expanded(
                child: Container(
                  color: Colors.orange.shade50, // Nền màu cam nhạt
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isUser = msg['isUser'];

                      return Align(
                        alignment:
                            isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment:
                              isUser
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                          children: [
                            // 1. BONG BÓNG CHAT BẰNG CHỮ (Giữ nguyên của bạn)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              constraints: const BoxConstraints(maxWidth: 260),
                              decoration: BoxDecoration(
                                color:
                                    isUser
                                        ? Colors.orange.shade600
                                        : Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(isUser ? 16 : 0),
                                  bottomRight: Radius.circular(isUser ? 0 : 16),
                                ),
                                border:
                                    isUser
                                        ? null
                                        : Border.all(
                                          color: Colors.orange.shade200,
                                        ),
                              ),
                              child: Text(
                                msg['text'],
                                style: TextStyle(
                                  color: isUser ? Colors.white : Colors.black87,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            ),

                            // 👉 2. THÊM MỚI: DANH SÁCH THẺ SẢN PHẨM ĐỂ BẤM (Chỉ hiện nếu AI có gửi sản phẩm)
                            if (!isUser &&
                                msg['products'] != null &&
                                (msg['products'] as List).isNotEmpty)
                              Container(
                                height: 80, // Chiều cao của thẻ sản phẩm mini
                                margin: const EdgeInsets.only(bottom: 16),
                                width: 280, // Giới hạn chiều ngang để cuộn
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: (msg['products'] as List).length,
                                  itemBuilder: (context, pIndex) {
                                    final pJson = msg['products'][pIndex];

                                    // Lấy link ảnh đầu tiên (an toàn)
                                    String imageUrl = '';
                                    if (pJson['images'] != null &&
                                        pJson['images'].isNotEmpty) {
                                      imageUrl =
                                          pJson['images'][0]['image'] ?? '';
                                    }

                                    return GestureDetector(
                                      onTap: () {
                                        // 👉 KHI BẤM VÀO: Chuyển thẳng sang trang Chi tiết
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (context) =>
                                                    ProductDetailScreen(
                                                      product: Product.fromJson(
                                                        pJson,
                                                      ),
                                                    ),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        width: 220, // Chiều dài mỗi thẻ
                                        margin: const EdgeInsets.only(
                                          right: 12,
                                        ),
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Colors.orange.shade100,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.05,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          children: [
                                            // Ảnh mini
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child:
                                                  imageUrl.isNotEmpty
                                                      ? Image.network(
                                                        imageUrl,
                                                        width: 60,
                                                        height: 60,
                                                        fit: BoxFit.cover,
                                                      )
                                                      : Container(
                                                        width: 60,
                                                        height: 60,
                                                        color:
                                                            Colors
                                                                .grey
                                                                .shade200,
                                                        child: const Icon(
                                                          Icons.image,
                                                          size: 20,
                                                        ),
                                                      ),
                                            ),
                                            const SizedBox(width: 10),
                                            // Tên và Giá
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    pJson['name'] ?? '',
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '${pJson['price']} đ',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          Colors
                                                              .orange
                                                              .shade700,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // 3. HIỆU ỨNG GÕ CHỮ
              if (_isTyping)
                Container(
                  color: Colors.orange.shade50,
                  padding: const EdgeInsets.only(left: 16, bottom: 8),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Đang suy nghĩ...',
                    style: TextStyle(
                      color: Colors.orange.shade700,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

              // 4. KHU VỰC NHẬP TIN NHẮN
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Hỏi về sản phẩm...',
                          hintStyle: TextStyle(color: Colors.grey.shade400),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _isTyping ? null : _sendMessage,
                      child: CircleAvatar(
                        backgroundColor: Colors.orange.shade700,
                        radius: 20,
                        child: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
