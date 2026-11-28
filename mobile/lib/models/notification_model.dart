enum NotificationType {
  message,
  documentReview,
  stageUpdate,
  appointment,
  apostilleSlotOpen,
  chatbotHandoff,
  clientInvite,
}

class AppNotification {
  final String id;
  final String recipientRole; // CONSULTANT | CLIENT | ALL
  final String? recipientUserId;
  final String? applicationId;
  final NotificationType type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.recipientRole,
    this.recipientUserId,
    this.applicationId,
    required this.type,
    required this.title,
    required this.body,
    this.isRead = false,
    required this.createdAt,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      recipientRole: recipientRole,
      recipientUserId: recipientUserId,
      applicationId: applicationId,
      type: type,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
