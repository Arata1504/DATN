class Chat {
  final String id;
  final String customerId;
  final String customerName;
  final String? customerImage;
  final String storeId;
  final String storeName;
  final String? storeImage;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int storeUnreadCount;
  final int customerUnreadCount;
  bool storeIsOnline;
  bool customerIsOnline;
  bool isStore;
  final DateTime createdAt;
  final String? storeOwnerId;

  Chat({
    required this.id,
    required this.customerId,
    required this.customerName,
    this.customerImage,
    required this.storeId,
    required this.storeName,
    this.storeImage,
    required this.lastMessage,
    required this.lastMessageTime,
    this.storeUnreadCount = 0,
    this.customerUnreadCount = 0,
    this.storeIsOnline = false,
    this.customerIsOnline = false,
    this.isStore = false,
    required this.createdAt,
    this.storeOwnerId,
  });

  // Helper methods để lấy thông tin theo perspective
  int getUnreadCount(bool isstore) =>
      isstore ? storeUnreadCount : customerUnreadCount;
  bool getIsOnline(bool isstore) => isstore ? customerIsOnline : storeIsOnline;
  String getOtherUserName(bool isstore) => isstore ? customerName : storeName;
  String? getOtherUserImage(bool isstore) =>
      isstore ? customerImage : storeImage;
  String getOtherUserId(bool isstore) => isstore ? customerId : storeId;

  factory Chat.fromJson(Map<String, dynamic> data) {
    return Chat(
      id: data['id']?.toString() ?? '', // API Python thường trả id trong body
      customerId: data['customer_id']?.toString() ?? '',
      customerName: data['customer_name'] ?? '',
      customerImage: data['customer_image'],
      storeId: data['store_id']?.toString() ?? '',
      storeOwnerId: data['store_owner_id']?.toString(),
      storeName: data['store_name'] ?? 'Cửa hàng',
      storeImage: data['store_image'],
      lastMessage: data['last_message'] ?? '',
      lastMessageTime:
          data['last_message_time'] != null
              ? DateTime.parse(data['last_message_time'].toString()).toLocal()
              : DateTime.now().toLocal(),
      storeUnreadCount: data['store_unread_count'] ?? 0,
      customerUnreadCount: data['customer_unread_count'] ?? 0,
      storeIsOnline: data['store_is_online'] ?? false,
      customerIsOnline: data['customer_is_online'] ?? false,
      isStore: data['is_store'] ?? false,
      createdAt:
          data['created_at'] != null
              ? DateTime.parse(data['created_at'].toString()).toLocal()
              : DateTime.now().toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'customer_name': customerName,
      'customer_image': customerImage,
      'store_id': storeId,
      'store_name': storeName,
      'store_image': storeImage,
      'last_message': lastMessage,
      'last_message_time': lastMessageTime.toIso8601String(),
      'store_unread_count': storeUnreadCount,
      'customer_unread_count': customerUnreadCount,
      'store_is_online': storeIsOnline,
      'customer_is_online': customerIsOnline,
      'is_store': isStore,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Chat copyWith({
    String? lastMessage,
    DateTime? lastMessageTime,
    int? storeUnreadCount,
    int? customerUnreadCount,
    bool? storeIsOnline,
    bool? customerIsOnline,
  }) {
    return Chat(
      id: id,
      customerId: customerId,
      customerName: customerName,
      customerImage: customerImage,
      storeId: storeId,
      storeName: storeName,
      storeImage: storeImage,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      storeUnreadCount: storeUnreadCount ?? this.storeUnreadCount,
      customerUnreadCount: customerUnreadCount ?? this.customerUnreadCount,
      storeIsOnline: storeIsOnline ?? this.storeIsOnline,
      customerIsOnline: customerIsOnline ?? this.customerIsOnline,
      createdAt: createdAt,
      storeOwnerId: storeOwnerId,
    );
  }
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final MessageType type;
  final MessageStatus status;
  final String? imageUrl;
  final String? productId;
  final String? productName;
  final String? productImage;
  final double? productPrice;

  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    this.type = MessageType.text,
    this.status = MessageStatus.sent,
    this.imageUrl,
    this.productId,
    this.productName,
    this.productImage,
    this.productPrice,
  });

  factory Message.fromJson(Map<String, dynamic> data) {
    MessageStatus status = MessageStatus.sent;
    final statusRaw = data['status'];
    if (statusRaw is String) {
      switch (statusRaw) {
        case 'delivered':
          status = MessageStatus.delivered;
          break;
        case 'read':
          status = MessageStatus.read;
          break;
        default:
          status = MessageStatus.sent;
      }
    }

    return Message(
      id: data['id']?.toString() ?? '',
      chatId: data['chat_id']?.toString() ?? '',
      senderId: data['sender_id']?.toString() ?? '',
      senderName: data['sender_name'] ?? '',
      content: data['content'] ?? '',
      timestamp:
          data['timestamp'] != null
              ? DateTime.parse(data['timestamp'].toString()).toLocal()
              : DateTime.now().toLocal(),
      type: _parseMessageType(data['type'] ?? 'text'),
      status: status,
      imageUrl: data['image_url'],
      productId: data['product_id']?.toString(),
      productName: data['product_name'],
      productImage: data['product_image'],
      productPrice:
          data['product_price'] != null
              ? double.tryParse(data['product_price'].toString())
              : null,
    );
  }

  static MessageType _parseMessageType(String type) {
    switch (type) {
      case 'image':
        return MessageType.image;
      case 'product':
        return MessageType.product;
      case 'system':
        return MessageType.system;
      default:
        return MessageType.text;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'sender_name': senderName,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'type': _messageTypeToString(type),
      'image_url': imageUrl,
      'product_id': productId,
      'product_name': productName,
      'product_image': productImage,
      'product_price': productPrice,
    };
  }

  String _messageTypeToString(MessageType type) {
    switch (type) {
      case MessageType.image:
        return 'image';
      case MessageType.product:
        return 'product';
      case MessageType.system:
        return 'system';
      default:
        return 'text';
    }
  }

  Message copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? content,
    DateTime? timestamp,
    MessageType? type,
    MessageStatus? status,
    String? imageUrl,
    String? productId,
    String? productName,
    String? productImage,
    double? productPrice,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImage: productImage ?? this.productImage,
      productPrice: productPrice ?? this.productPrice,
    );
  }
}

enum MessageType { text, image, product, system }

enum MessageStatus { sent, delivered, read }
