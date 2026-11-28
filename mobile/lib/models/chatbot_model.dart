class ChatbotMessage {
  final String id;
  final bool isUser;
  final String text;
  final bool isAmbiguousClarification;
  final bool requiresConsultantHandoff;
  final String? originalQuery;
  final bool handedOff;
  final DateTime timestamp;

  const ChatbotMessage({
    required this.id,
    required this.isUser,
    required this.text,
    this.isAmbiguousClarification = false,
    this.requiresConsultantHandoff = false,
    this.originalQuery,
    this.handedOff = false,
    required this.timestamp,
  });

  ChatbotMessage copyWith({bool? handedOff}) {
    return ChatbotMessage(
      id: id,
      isUser: isUser,
      text: text,
      isAmbiguousClarification: isAmbiguousClarification,
      requiresConsultantHandoff: requiresConsultantHandoff,
      originalQuery: originalQuery,
      handedOff: handedOff ?? this.handedOff,
      timestamp: timestamp,
    );
  }
}

class ChatbotHandoffRecord {
  final String id;
  final String applicationId;
  final String clientName;
  final String query;
  final String contextSummary;
  final bool isResolved;
  final DateTime createdAt;

  const ChatbotHandoffRecord({
    required this.id,
    required this.applicationId,
    required this.clientName,
    required this.query,
    required this.contextSummary,
    this.isResolved = false,
    required this.createdAt,
  });

  ChatbotHandoffRecord copyWith({bool? isResolved}) {
    return ChatbotHandoffRecord(
      id: id,
      applicationId: applicationId,
      clientName: clientName,
      query: query,
      contextSummary: contextSummary,
      isResolved: isResolved ?? this.isResolved,
      createdAt: createdAt,
    );
  }
}
