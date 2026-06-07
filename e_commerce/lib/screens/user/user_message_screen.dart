import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/screens/user/user_chat_detail_screen.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/models/chat.dart';

class UserMessageScreen extends StatefulWidget {
  const UserMessageScreen({super.key});

  @override
  State<UserMessageScreen> createState() => _UserMessageScreenState();
}

class _UserMessageScreenState extends State<UserMessageScreen> {
  Chat? _selectedChat;

  @override
  void initState() {
    super.initState();
    final authService = Provider.of<AuthService>(context, listen: false);
    final chatService = Provider.of<ChatService>(context, listen: false);
    final user = authService.currentUser;

    if (user != null) {
      chatService.setCustomerOnlineForAllChats(user.id.toString(), true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    if (!authService.isAuth || user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Tin nhắn', style: TextStyle(color: Colors.black)),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text(
                'Vui lòng đăng nhập để xem tin nhắn',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }
    final chatService = Provider.of<ChatService>(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Consumer<ChatService>(
        builder: (context, chatService, child) {
          bool isWeb = MediaQuery.of(context).size.width >= 800;
          if (isWeb) {
            Chat? currentActiveChat;
            if (_selectedChat != null) {
              try {
                currentActiveChat = chatService.userChats.firstWhere(
                  (c) => c.id == _selectedChat!.id,
                );
              } catch (e) {
                currentActiveChat = _selectedChat;
              }
            }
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
                      currentActiveChat == null
                          ? _buildWebPlaceholder()
                          : UserChatDetailScreen(
                            chat: currentActiveChat,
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
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
          ),
          child: const SafeArea(
            bottom: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tin nhắn',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Consumer<ChatService>(
            builder: (context, chatService, child) {
              if (chatService.userChats.isEmpty) {
                return _buildEmptyState();
              }
              return RefreshIndicator(
                onRefresh: () async {
                  final user =
                      Provider.of<AuthService>(
                        context,
                        listen: false,
                      ).currentUser;
                  if (user != null) {
                    await chatService.getUserChats(user.id.toString());
                  }
                },
                child: ListView.builder(
                  itemCount: chatService.userChats.length,
                  itemBuilder: (context, index) {
                    final chat = chatService.userChats[index];
                    final isSelected = isWeb && _selectedChat?.id == chat.id;
                    return _buildChatItem(
                      context,
                      chat,
                      chatService,
                      isWeb,
                      isSelected,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChatItem(
    BuildContext context,
    Chat chat,
    ChatService chatService,
    bool isWeb,
    bool isSelected,
  ) {
    // 👉 ĐÃ SỬA: Ép avatar danh sách qua Cloudinary
    String cloudinaryAvatar = Helpers.getCloudinaryAvatar(
      chat.getOtherUserImage(false),
    );

    return InkWell(
      key: ValueKey(chat.id),
      onTap: () {
        chatService.markAsRead(chat.id, false);
        if (isWeb) {
          setState(() => _selectedChat = chat);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UserChatDetailScreen(chat: chat),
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
                  backgroundColor: Colors.blueAccent,
                  backgroundImage:
                      chat.getOtherUserImage(false) != null
                          ? NetworkImage(
                            Uri.encodeFull(
                              Helpers.getCloudinaryAvatar(
                                chat.getOtherUserImage(false)!,
                              ),
                            ),
                          )
                          : null,
                  child:
                      cloudinaryAvatar.isEmpty
                          ? Text(
                            chat.getOtherUserName(false)[0],
                            style: const TextStyle(color: Colors.white),
                          )
                          : null,
                ),
                if (chat.getIsOnline(false))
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
                        chat.getOtherUserName(false),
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
                                chat.getUnreadCount(false) > 0
                                    ? Colors.black87
                                    : Colors.grey[600],
                            fontWeight:
                                chat.getUnreadCount(false) > 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (chat.getUnreadCount(false) > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            chat.getUnreadCount(false) > 9
                                ? '9+'
                                : chat.getUnreadCount(false).toString(),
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
            Icon(Icons.chat, size: 100, color: Colors.blue[100]),
            const SizedBox(height: 24),
            const Text(
              'Chào mừng đến với tin nhắn!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Khám phá những tiện ích hỗ trợ làm việc và trò chuyện.',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'Chưa có tin nhắn nào',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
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
