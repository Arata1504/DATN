import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/screens/seller/store_chat_detail_screen.dart';
import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/models/chat.dart';

class StoreMessageScreen extends StatefulWidget {
  const StoreMessageScreen({super.key});

  @override
  State<StoreMessageScreen> createState() => _StoreMessageScreenState();
}

class _StoreMessageScreenState extends State<StoreMessageScreen> {
  Chat? _selectedChat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatService = Provider.of<ChatService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);

      if (authService.currentUser != null) {
        chatService.setCustomerOnlineForAllChats(
          authService.currentUser!.id.toString(),
          true,
        );
      }
      chatService.getStoreChats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Consumer<ChatService>(
        builder: (context, chatService, child) {
          bool isWeb = MediaQuery.of(context).size.width >= 800;

          if (isWeb) {
            return Row(
              children: [
                Container(
                  width: 350,
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: Colors.grey[300]!)),
                  ),
                  child: _buildChatList(chatService, isWeb),
                ),
                Expanded(
                  child:
                      _selectedChat == null
                          ? _buildWebPlaceholder()
                          : StoreChatDetailScreen(
                            chat: _selectedChat!,
                            isWebPane: true,
                          ),
                ),
              ],
            );
          }
          return _buildChatList(chatService, isWeb);
        },
      ),
    );
  }

  Widget _buildChatList(ChatService chatService, bool isWeb) {
    final isStore = true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tin nhắn',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Quản lý tin nhắn với khách hàng',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
        Expanded(
          child:
              chatService.storeChats.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Chưa có tin nhắn nào',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                  : RefreshIndicator(
                    onRefresh: () async {
                      await chatService.getStoreChats();
                    },
                    child: ListView.builder(
                      itemCount: chatService.storeChats.length,
                      itemBuilder: (context, index) {
                        final chat = chatService.storeChats[index];
                        final isSelected =
                            isWeb && _selectedChat?.id == chat.id;
                        return _buildChatItem(
                          context,
                          chat,
                          chatService,
                          isStore,
                          isWeb,
                          isSelected,
                        );
                      },
                    ),
                  ),
        ),
      ],
    );
  }

  Widget _buildChatItem(
    BuildContext context,
    Chat chat,
    ChatService chatService,
    bool isStore,
    bool isWeb,
    bool isSelected,
  ) {
    // 👉 ĐÃ SỬA: Ép và làm sạch avatar danh sách qua Cloudinary
    String cloudinaryAvatar = Helpers.getCloudinaryAvatar(
      chat.getOtherUserImage(isStore),
    );

    return InkWell(
      key: ValueKey(chat.id),
      onTap: () {
        chatService.markAsRead(chat.id, true);
        if (isWeb) {
          setState(() => _selectedChat = chat);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StoreChatDetailScreen(chat: chat),
            ),
          );
        }
      },
      child: Container(
        color: isSelected ? Colors.blue[50] : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Theme.of(context).primaryColor,
                  backgroundImage:
                      cloudinaryAvatar.isNotEmpty
                          ? NetworkImage(Uri.encodeFull(cloudinaryAvatar))
                          : null,
                  child:
                      cloudinaryAvatar.isEmpty
                          ? Text(
                            chat.getOtherUserName(isStore)[0],
                            style: const TextStyle(color: Colors.white),
                          )
                          : null,
                ),
                if (chat.getIsOnline(isStore))
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        chat.getOtherUserName(isStore),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _formatTime(chat.lastMessageTime),
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          chat.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:
                                chat.getUnreadCount(isStore) > 0
                                    ? Colors.black87
                                    : Colors.grey[600],
                            fontWeight:
                                chat.getUnreadCount(isStore) > 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (chat.getUnreadCount(isStore) > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            chat.getUnreadCount(isStore) > 9
                                ? '9+'
                                : chat.getUnreadCount(isStore).toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebPlaceholder() {
    return Container(
      color: const Color(0xFFFAFAFA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront, size: 100, color: Colors.blue[100]),
            const SizedBox(height: 24),
            const Text(
              'Kênh người bán',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Chọn một cuộc trò chuyện để bắt đầu tư vấn khách hàng.',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    if (difference.inDays > 7) return '${time.day}/${time.month}';
    if (difference.inDays > 0) return '${difference.inDays} ngày';
    if (difference.inHours > 0) return '${difference.inHours} giờ';
    if (difference.inMinutes > 0) return '${difference.inMinutes} phút';
    return 'Vừa xong';
  }
}
