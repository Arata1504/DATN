import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:e_commerce/main.dart';
import 'package:e_commerce/services/notification_service.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:e_commerce/models/chat.dart';
import 'package:e_commerce/utils/api_constants.dart';

class ChatService with ChangeNotifier {
  List<Chat> _userChats = [];
  List<Chat> _storeChats = [];
  List<Message> _currentChatMessages = [];

  // Quản lý MẠNG LƯỚI KẾT NỐI (Đa kênh)
  final Map<String, WebSocketChannel> _channels = {};
  String? _currentUserId;
  String? currentActiveChatId;

  List<Chat> get userChats => _userChats;
  List<Chat> get storeChats => _storeChats;
  List<Message> get currentChatMessages => _currentChatMessages;

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token =
        prefs.getString('user_token') ?? prefs.getString('auth_token') ?? '';
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Token $token',
    };
  }

  // ==========================================
  // 1. WEBSOCKET (XỬ LÝ REALTIME)
  // ==========================================

  Future<void> connectAllWebSockets(String userId) async {
    _currentUserId = userId;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token') ?? '';

    setCustomerOnlineForAllChats(userId, true);

    final allChats = [..._userChats, ..._storeChats];

    for (var chat in allChats) {
      if (_channels.containsKey(chat.id)) continue;

      String baseUrl = ApiConstants.baseUrl.replaceAll('/api', '');
      String protocol = baseUrl.startsWith('https') ? 'wss' : 'ws';
      String rawDomain = baseUrl
          .replaceAll('https://', '')
          .replaceAll('http://', '');

      if (rawDomain.endsWith('/')) {
        rawDomain = rawDomain.substring(0, rawDomain.length - 1);
      }

      final wsUrl = Uri.parse(
        '$protocol://$rawDomain/ws/chat/${chat.id}/?token=$token',
      );
      final channel = WebSocketChannel.connect(wsUrl);
      _channels[chat.id] = channel;

      channel.stream.listen(
        (message) {
          final decoded = jsonDecode(message);
          _handleIncomingData(decoded);
        },
        onError: (e) => print("❌ Lỗi WS (Phòng ${chat.id}): $e"),
        onDone: () {
          if (_channels.containsKey(chat.id)) {
            _channels.remove(chat.id);
          }
        },
      );
    }
  }

  void disconnectAllWebSockets() {
    if (_currentUserId != null) {
      setCustomerOnlineForAllChats(_currentUserId!, false);
    }

    final openChannels = _channels.values.toList();
    for (var channel in openChannels) {
      channel.sink.close();
    }
    _channels.clear();
    _currentUserId = null;
  }

  void _handleIncomingData(Map<String, dynamic> data) {
    if (data['type'] == 'presence_update') {
      final String userId = data['user_id'].toString();
      final bool isOnline = data['is_online'];

      bool hasChanges = false;
      List<Chat> updatedUserChats = List.from(_userChats);
      for (int i = 0; i < updatedUserChats.length; i++) {
        var chat = updatedUserChats[i];
        bool isCustomerMatch = chat.customerId == userId;
        bool isStoreMatch =
            chat.storeOwnerId != null && chat.storeOwnerId == userId;

        if (isCustomerMatch || isStoreMatch) {
          updatedUserChats[i] = chat.copyWith(
            customerIsOnline:
                isCustomerMatch ? isOnline : chat.customerIsOnline,
            storeIsOnline: isStoreMatch ? isOnline : chat.storeIsOnline,
          );
          hasChanges = true;
        }
      }

      List<Chat> updatedStoreChats = List.from(_storeChats);
      for (int i = 0; i < updatedStoreChats.length; i++) {
        var chat = updatedStoreChats[i];
        bool isCustomerMatch = chat.customerId == userId;
        bool isStoreMatch =
            chat.storeOwnerId != null && chat.storeOwnerId == userId;

        if (isCustomerMatch || isStoreMatch) {
          updatedStoreChats[i] = chat.copyWith(
            customerIsOnline:
                isCustomerMatch ? isOnline : chat.customerIsOnline,
            storeIsOnline: isStoreMatch ? isOnline : chat.storeIsOnline,
          );
          hasChanges = true;
        }
      }

      if (hasChanges) {
        _userChats = updatedUserChats;
        _storeChats = updatedStoreChats;
        notifyListeners();
      }
    } else if (data['type'] == 'new_message') {
      final msg = Message.fromJson(data['message']);

      if (currentActiveChatId == msg.chatId ||
          (_currentChatMessages.isNotEmpty &&
              _currentChatMessages.first.chatId == msg.chatId)) {
        if (!_currentChatMessages.any(
          (m) => m.timestamp == msg.timestamp && m.content == msg.content,
        )) {
          _currentChatMessages.add(msg);
        }
      }

      _updateChatListWithNewMessage(msg);

      if (msg.senderId != _currentUserId && currentActiveChatId != msg.chatId) {
        if (kIsWeb) {
          final context = globalMessengerKey.currentContext;
          if (context != null) {
            final screenWidth = MediaQuery.of(context).size.width;

            Chat? targetChat;
            bool isStoreContext = false;

            try {
              targetChat = _userChats.firstWhere((c) => c.id == msg.chatId);
              isStoreContext = false;
            } catch (e) {
              try {
                targetChat = _storeChats.firstWhere((c) => c.id == msg.chatId);
                isStoreContext = true;
              } catch (e) {}
            }

            String senderName = msg.senderName;
            String? avatarUrl;

            if (targetChat != null) {
              senderName = targetChat.getOtherUserName(isStoreContext);
              avatarUrl = targetChat.getOtherUserImage(isStoreContext);
            }

            final player = AudioPlayer();
            player.play(UrlSource('assets/sounds/message-sound.mp3'));

            globalMessengerKey.currentState?.showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                margin: EdgeInsets.only(
                  bottom: 24,
                  right: 24,
                  left: screenWidth > 400 ? screenWidth - 374 : 24,
                ),
                elevation: 6,
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
                content: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.blueAccent,
                      backgroundImage:
                          (avatarUrl != null && avatarUrl.isNotEmpty)
                              ? NetworkImage(
                                Uri.encodeFull(
                                  Helpers.getCloudinaryAvatar(avatarUrl),
                                ),
                              )
                              : null,
                      child:
                          (avatarUrl == null || avatarUrl.isEmpty)
                              ? Text(
                                senderName[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                              : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            senderName,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            msg.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                duration: const Duration(seconds: 4),
              ),
            );
          }
        } else {
          NotificationService.showNotification(
            title: msg.senderName,
            body: msg.content,
          );
        }
      }
    } else if (data['type'] == 'messages_read') {
      final readerId = data['reader_id'].toString();

      if (readerId != _currentUserId) {
        bool hasChanges = false;
        for (int i = 0; i < _currentChatMessages.length; i++) {
          if (_currentChatMessages[i].senderId == _currentUserId &&
              _currentChatMessages[i].status != MessageStatus.read) {
            _currentChatMessages[i] = _currentChatMessages[i].copyWith(
              status: MessageStatus.read,
            );
            hasChanges = true;
          }
        }
        if (hasChanges) notifyListeners();
      }
    }
  }

  void _updateChatListWithNewMessage(Message msg) {
    final uIndex = _userChats.indexWhere((c) => c.id == msg.chatId);
    if (uIndex != -1) {
      final chat = _userChats[uIndex];
      int newUnread = chat.customerUnreadCount;
      if (msg.senderId != _currentUserId) {
        newUnread++;
      }

      _userChats[uIndex] = chat.copyWith(
        lastMessage: msg.content,
        lastMessageTime: msg.timestamp,
        customerUnreadCount: newUnread,
      );
      final updated = _userChats.removeAt(uIndex);
      _userChats.insert(0, updated);
    }

    final sIndex = _storeChats.indexWhere((c) => c.id == msg.chatId);
    if (sIndex != -1) {
      final chat = _storeChats[sIndex];
      int newUnread = chat.storeUnreadCount;
      if (msg.senderId != _currentUserId) {
        newUnread++;
      }

      _storeChats[sIndex] = chat.copyWith(
        lastMessage: msg.content,
        lastMessageTime: msg.timestamp,
        storeUnreadCount: newUnread,
      );
      final updated = _storeChats.removeAt(sIndex);
      _storeChats.insert(0, updated);
    }
    notifyListeners();
  }

  // ==========================================
  // 2. REST API (TẢI DỮ LIỆU)
  // ==========================================

  Future<void> getUserChats(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/chats/user/$userId/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        _userChats =
            (jsonDecode(response.body) as List)
                .map((json) => Chat.fromJson(json))
                .toList();
        notifyListeners();
        connectAllWebSockets(userId);
      }
    } catch (e) {}
  }

  Future<void> getStoreChats() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/chats/store/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        _storeChats =
            (jsonDecode(response.body) as List)
                .map((json) => Chat.fromJson(json))
                .toList();
        notifyListeners();

        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('user_id') ?? '';
        if (userId.isNotEmpty) connectAllWebSockets(userId);
      }
    } catch (e) {}
  }

  Future<void> getChatMessages(String chatId) async {
    _currentChatMessages = [];
    notifyListeners();
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/chats/$chatId/messages/'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _currentChatMessages =
            data.map((json) => Message.fromJson(json)).toList();
        notifyListeners();
      }
    } catch (e) {
      print('Lỗi getChatMessages: $e');
    }
  }

  Future<Chat?> getOrCreateChatWithStore(String storeId) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/chats/get-or-create/'),
        headers: await _getHeaders(),
        body: jsonEncode({'store_id': storeId}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final chat = Chat.fromJson(data);

        if (!_userChats.any((c) => c.id == chat.id)) {
          _userChats.insert(0, chat);
          notifyListeners();
          if (_currentUserId != null) connectAllWebSockets(_currentUserId!);
        }
        return chat;
      }
    } catch (e) {
      print('Lỗi tạo phòng chat: $e');
    }
    return null;
  }

  Future<void> sendMessage(String chatId, String content) async {
    if (_currentUserId == null) return;

    final newMessage = {
      'chat_id': chatId,
      'sender_id': _currentUserId,
      'content': content,
      'type': 'text',
    };

    if (_channels.containsKey(chatId)) {
      _channels[chatId]!.sink.add(
        jsonEncode({'action': 'send_message', 'data': newMessage}),
      );
    }
  }

  Future<void> setCustomerOnlineForAllChats(
    String userId,
    bool isOnline,
  ) async {
    try {
      await http.put(
        Uri.parse('${ApiConstants.baseUrl}/chats/update-status/'),
        headers: await _getHeaders(),
        body: jsonEncode({'is_online': isOnline}),
      );
    } catch (e) {}
  }

  Future<void> setStoreOnlineForAllChats(String storeId, bool isOnline) async {}
  Future<void> setChatOnlineStatus(
    String chatId,
    bool isStore,
    bool isOnline,
  ) async {}

  Future<void> markAsRead(String chatId, bool isStore) async {
    if (!isStore) {
      final index = _userChats.indexWhere((c) => c.id == chatId);
      if (index != -1) {
        _userChats[index] = _userChats[index].copyWith(customerUnreadCount: 0);
      }
    } else {
      final index = _storeChats.indexWhere((c) => c.id == chatId);
      if (index != -1) {
        _storeChats[index] = _storeChats[index].copyWith(storeUnreadCount: 0);
      }
    }
    notifyListeners();

    try {
      await http.put(
        Uri.parse('${ApiConstants.baseUrl}/chats/$chatId/read/'),
        headers: await _getHeaders(),
        body: jsonEncode({'is_store': isStore}),
      );
    } catch (e) {
      print("Lỗi reset tin nhắn trên server: $e");
    }
    if (_channels.containsKey(chatId) && _currentUserId != null) {
      _channels[chatId]!.sink.add(
        jsonEncode({
          'action': 'mark_read',
          'data': {'chat_id': chatId, 'user_id': _currentUserId},
        }),
      );
    }
  }

  void connectWebSocket(String chatId, String userId) {}
  void disconnectWebSocket() {}
  int get unreadCustomerChatsCount =>
      _userChats.where((c) => c.customerUnreadCount > 0).length;
  int get unreadStoreChatsCount =>
      _storeChats.where((c) => c.storeUnreadCount > 0).length;
}
