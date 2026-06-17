import '../../core/utils/enums.dart';

class MessageModel {
  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final String content;
  final MessageType type;
  final bool isRead;
  final DateTime timestamp;

  const MessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.type,
    this.isRead = false,
    required this.timestamp,
  });

  bool isMine(String currentUserId) => senderId == currentUserId;
}
