import 'package:e_commerce/models/chat.dart';

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final MessageType type;
  final MessageStatus status;

  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    this.type = MessageType.text,
    required this.status,
  });

  static MessageType _parseMessageType(dynamic value) {
    if (value is MessageType) return value;
    final str = value?.toString() ?? 'text';
    final lower = str.toLowerCase();
    if (lower.contains('image')) return MessageType.image;
    if (lower.contains('system')) return MessageType.system;
    return MessageType.text;
  }

  factory Message.fromFirestore(Map<String, dynamic> data, String documentId) {
    // Xử lý timestamp an toàn
    DateTime timestamp;
    if (data['timestamp'] is DateTime) {
      timestamp = data['timestamp'] as DateTime;
    } else if (data['timestamp'] != null) {
      // Fallback nếu timestamp là kiểu khác
      timestamp = DateTime.parse(data['timestamp'].toString());
    } else {
      // Nếu timestamp null, dùng thời gian hiện tại
      timestamp = DateTime.now();
    }

    return Message(
      id: documentId,
      chatId: data['chatId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      content: data['content'] ?? '',
      timestamp: timestamp,
      type: _parseMessageType(data['type'] ?? 'text'),
      status: MessageStatus.sent,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chatId': chatId,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
    };
  }
}

enum MessageType { text, image, system }
