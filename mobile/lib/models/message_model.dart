enum MessageType { text, voice, file, chatbotHandoff }

class ChatMessage {
  final String id;
  final String applicationId;
  final String senderId;
  final String senderName;
  final String senderRole; // Consultant | Client | System
  final MessageType type;
  final String text;
  final String language; // EN | UR
  final int? voiceDurationSec;
  final String? attachmentName;
  final String? attachmentSize;
  final bool isRead;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.applicationId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.type,
    required this.text,
    this.language = 'EN',
    this.voiceDurationSec,
    this.attachmentName,
    this.attachmentSize,
    this.isRead = false,
    required this.sentAt,
  });

  ChatMessage copyWith({bool? isRead}) {
    return ChatMessage(
      id: id,
      applicationId: applicationId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      type: type,
      text: text,
      language: language,
      voiceDurationSec: voiceDurationSec,
      attachmentName: attachmentName,
      attachmentSize: attachmentSize,
      isRead: isRead ?? this.isRead,
      sentAt: sentAt,
    );
  }
}
