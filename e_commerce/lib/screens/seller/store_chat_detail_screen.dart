import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/services/store_service.dart';
import 'package:e_commerce/models/chat.dart';

class StoreChatDetailScreen extends StatefulWidget {
  final Chat chat;
  final bool isWebPane;

  const StoreChatDetailScreen({
    super.key,
    required this.chat,
    this.isWebPane = false,
  });

  @override
  State<StoreChatDetailScreen> createState() => _StoreChatDetailScreenState();
}

class _StoreChatDetailScreenState extends State<StoreChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  String? _storeId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatService = Provider.of<ChatService>(context, listen: false);
      chatService.getChatMessages(widget.chat.id);
      chatService.setChatOnlineStatus(widget.chat.id, true, true);
      chatService.markAsRead(widget.chat.id, true);

      final storeService = Provider.of<StoreService>(context, listen: false);
      setState(() {
        _storeId = storeService.currentStoreId;
      });
    });
  }

  @override
  void didUpdateWidget(covariant StoreChatDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chat.id != widget.chat.id) {
      final chatService = Provider.of<ChatService>(context, listen: false);
      chatService.getChatMessages(widget.chat.id);
      chatService.setChatOnlineStatus(widget.chat.id, true, true);
      chatService.markAsRead(widget.chat.id, true);
    }
  }

  @override
  void dispose() {
    final chatService = Provider.of<ChatService>(context, listen: false);
    chatService.setChatOnlineStatus(widget.chat.id, true, false);

    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final chatService = Provider.of<ChatService>(context, listen: false);
    chatService.sendMessage(widget.chat.id, _messageController.text);
    _messageController.clear();
    _focusNode.requestFocus();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatService = Provider.of<ChatService>(context);
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    final currentUserId = user?.id.toString() ?? '';
    final isStore = true;

    Chat currentChat = widget.chat;
    try {
      currentChat = chatService.storeChats.firstWhere(
        (c) => c.id == widget.chat.id,
      );
    } catch (e) {}

    String otherUserImg = Helpers.getCloudinaryAvatar(
      currentChat.getOtherUserImage(isStore),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFE5E5EA),
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isWebPane,
        elevation: 1,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  backgroundImage:
                      otherUserImg.isNotEmpty
                          ? NetworkImage(Uri.encodeFull(otherUserImg))
                          : null,
                  child:
                      otherUserImg.isEmpty
                          ? Text(
                            currentChat.getOtherUserName(isStore)[0],
                            style: const TextStyle(color: Colors.white),
                          )
                          : null,
                ),
                if (currentChat.getIsOnline(isStore))
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentChat.getOtherUserName(isStore),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                Text(
                  currentChat.getIsOnline(isStore)
                      ? 'Đang hoạt động'
                      : 'Ngoại tuyến',
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        currentChat.getIsOnline(isStore)
                            ? Colors.green
                            : Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Consumer<ChatService>(
              builder: (context, chatService, child) {
                return chatService.currentChatMessages.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                      reverse: true,
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: chatService.currentChatMessages.length,
                      itemBuilder: (context, index) {
                        final message =
                            chatService.currentChatMessages[chatService
                                    .currentChatMessages
                                    .length -
                                1 -
                                index];
                        final isMe =
                            (message.senderId == currentUserId) ||
                            (_storeId != null && message.senderId == _storeId);

                        return _buildMessageBubble(message, isMe);
                      },
                    );
              },
            ),
          ),
          _buildMessageInput(),
        ],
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
            'Bắt đầu cuộc trò chuyện',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            'Hãy gửi lời chào đến ${widget.chat.storeName}',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message, bool isMe) {
    String bubbleCustomerImg = Helpers.getCloudinaryAvatar(
      widget.chat.getOtherUserImage(true),
    );
    String bubbleStoreImg = Helpers.getCloudinaryAvatar(widget.chat.storeImage);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              backgroundColor: Colors.blueAccent,
              radius: 14,
              backgroundImage:
                  bubbleCustomerImg.isNotEmpty
                      ? NetworkImage(Uri.encodeFull(bubbleCustomerImg))
                      : null,
              child:
                  bubbleCustomerImg.isEmpty
                      ? Text(
                        widget.chat.getOtherUserName(true)[0],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      )
                      : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFF007AFF) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft:
                      isMe
                          ? const Radius.circular(16)
                          : const Radius.circular(4),
                  bottomRight:
                      isMe
                          ? const Radius.circular(4)
                          : const Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    message.content,
                    style: TextStyle(
                      color: isMe ? Colors.white : Colors.black,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        Helpers.formatMessageTime(message.timestamp),
                        style: TextStyle(
                          color: isMe ? Colors.white70 : Colors.grey[500],
                          fontSize: 11,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 6),
                        Text(
                          message.status == MessageStatus.read
                              ? 'Đã xem'
                              : 'Đã gửi',
                          style: TextStyle(
                            color:
                                message.status == MessageStatus.read
                                    ? Colors.white
                                    : Colors.white70,
                            fontSize: 10,
                            fontWeight:
                                message.status == MessageStatus.read
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          message.status == MessageStatus.read
                              ? Icons.done_all
                              : Icons.check,
                          size: 14,
                          color:
                              message.status == MessageStatus.read
                                  ? Colors.white
                                  : Colors.white70,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              radius: 14,
              backgroundImage:
                  bubbleStoreImg.isNotEmpty
                      ? NetworkImage(Uri.encodeFull(bubbleStoreImg))
                      : null,
              child:
                  bubbleStoreImg.isEmpty
                      ? const Icon(Icons.store, size: 16, color: Colors.white)
                      : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 8, bottom: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE5E5EA))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _messageController,
                focusNode: _focusNode,
                decoration: const InputDecoration(
                  hintText: 'Nhập tin nhắn tới khách hàng...',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: const Color(0xFF007AFF),
            radius: 20,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 18),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}
