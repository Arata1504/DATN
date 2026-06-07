import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/models/chat.dart';

class UserChatDetailScreen extends StatefulWidget {
  final Chat chat;
  final bool isWebPane; // CỜ KIỂM TRA XEM CÓ ĐANG GHÉP TRÊN WEB KHÔNG

  const UserChatDetailScreen({
    super.key,
    required this.chat,
    this.isWebPane = false,
  });

  @override
  State<UserChatDetailScreen> createState() => _UserChatDetailScreenState();
}

class _UserChatDetailScreenState extends State<UserChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  late ChatService _chatService;
  late AuthService _authService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatService = Provider.of<ChatService>(context, listen: false);
    _authService = Provider.of<AuthService>(context, listen: false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatService.getChatMessages(widget.chat.id);
      _chatService.setChatOnlineStatus(widget.chat.id, false, true);
      _chatService.markAsRead(widget.chat.id, false);
    });
  }

  @override
  void didUpdateWidget(covariant UserChatDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chat.id != widget.chat.id) {
      _loadChatData();
    }
  }

  void _loadChatData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatService.getChatMessages(widget.chat.id);
      _chatService.setChatOnlineStatus(widget.chat.id, false, true);
      _chatService.markAsRead(widget.chat.id, false);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    _chatService.sendMessage(widget.chat.id, _messageController.text);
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
    final isStore = false;
    Chat currentChat = widget.chat;
    try {
      currentChat = chatService.userChats.firstWhere(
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
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.blueAccent,
              backgroundImage:
                  currentChat.getOtherUserImage(isStore) != null
                      ? NetworkImage(
                        Uri.encodeFull(
                          Helpers.getCloudinaryAvatar(
                            currentChat.getOtherUserImage(isStore)!,
                          ),
                        ),
                      )
                      : null,
              child:
                  otherUserImg.isEmpty
                      ? Text(
                        currentChat.getOtherUserName(isStore)[0],
                        style: const TextStyle(color: Colors.white),
                      )
                      : null,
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
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz, color: Colors.black),
            onPressed: _showMoreOptions,
          ),
        ],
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
                        final isMe = message.senderId == currentUserId;
                        return _buildMessageBubble(message, isMe, user);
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
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white,
            child: Icon(Icons.handshake, size: 40, color: Colors.blue[300]),
          ),
          const SizedBox(height: 16),
          Text(
            'Hãy gửi lời chào đến ${widget.chat.getOtherUserName(false)}',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message, bool isMe, dynamic currentUser) {
    String bubbleOtherImg = Helpers.getCloudinaryAvatar(
      widget.chat.getOtherUserImage(false),
    );
    String myAvatarImg = Helpers.getCloudinaryAvatar(currentUser?.avatarUrl);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: Colors.blueAccent,
              backgroundImage:
                  widget.chat.getOtherUserImage(false) != null
                      ? NetworkImage(
                        Uri.encodeFull(
                          Helpers.getCloudinaryAvatar(
                            widget.chat.getOtherUserImage(false)!,
                          ),
                        ),
                      )
                      : null,
              child:
                  bubbleOtherImg.isEmpty
                      ? Text(
                        widget.chat.getOtherUserName(false)[0],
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
              radius: 14,
              backgroundColor: Colors.grey[300],
              backgroundImage:
                  myAvatarImg.isNotEmpty
                      ? NetworkImage(Uri.encodeFull(myAvatarImg))
                      : null,
              child:
                  myAvatarImg.isEmpty
                      ? const Icon(Icons.person, size: 16, color: Colors.white)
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
                  hintText: 'Nhập tin nhắn tới cửa hàng...',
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

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.store),
                title: const Text('Xem cửa hàng'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.report),
                title: const Text('Báo cáo'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.block),
                title: const Text('Chặn cửa hàng'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Xóa cuộc trò chuyện'),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteConfirmation();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Xóa cuộc trò chuyện'),
            content: const Text('Bạn có chắc muốn xóa cuộc trò chuyện này?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Xóa'),
              ),
            ],
          ),
    );
  }
}
