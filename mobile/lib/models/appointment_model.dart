enum AppointmentStatus { notScheduled, slotAvailable, booked, completed }

class AppointmentRecord {
  final String id;
  final String applicationId;
  final String title;
  final AppointmentStatus status;
  final DateTime? scheduledAt;
  final List<String> requirements;
  final String notes;
  final DateTime updatedAt;

  const AppointmentRecord({
    required this.id,
    required this.applicationId,
    required this.title,
    required this.status,
    this.scheduledAt,
    required this.requirements,
    required this.notes,
    required this.updatedAt,
  });

  AppointmentRecord copyWith({
    AppointmentStatus? status,
    DateTime? scheduledAt,
    String? notes,
    DateTime? updatedAt,
  }) {
    return AppointmentRecord(
      id: id,
      applicationId: applicationId,
      title: title,
      status: status ?? this.status,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      requirements: requirements,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ApostilleCheckLog {
  final String id;
  final String applicationId;
  final DateTime checkedAt;
  final bool slotAvailable;
  final String message;

  const ApostilleCheckLog({
    required this.id,
    required this.applicationId,
    required this.checkedAt,
    required this.slotAvailable,
    required this.message,
  });
}
