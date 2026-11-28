enum StageStatus { pending, inProgress, completed }

class ApplicationStageState {
  final String stageKey;
  final String title;
  final String urduTitle;
  final StageStatus status;
  final String notes;
  final DateTime updatedAt;
  final String updatedBy;

  const ApplicationStageState({
    required this.stageKey,
    required this.title,
    required this.urduTitle,
    required this.status,
    required this.notes,
    required this.updatedAt,
    required this.updatedBy,
  });

  ApplicationStageState copyWith({
    StageStatus? status,
    String? notes,
    DateTime? updatedAt,
    String? updatedBy,
  }) {
    return ApplicationStageState(
      stageKey: stageKey,
      title: title,
      urduTitle: urduTitle,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }
}

class StageHistoryEntry {
  final String id;
  final String stageTitle;
  final String statusLabel;
  final String note;
  final String changedBy;
  final DateTime timestamp;

  const StageHistoryEntry({
    required this.id,
    required this.stageTitle,
    required this.statusLabel,
    required this.note,
    required this.changedBy,
    required this.timestamp,
  });
}

class AuditLogEntry {
  final String id;
  final String action;
  final String details;
  final String actorName;
  final DateTime timestamp;

  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.details,
    required this.actorName,
    required this.timestamp,
  });
}

class VisaApplication {
  final String id;
  final String caseCode;
  final String clientId;
  final String clientName;
  final String clientEmail;
  final String visaCategory;
  final String destinationCountry;
  final List<String> assignedConsultantIds;
  final String currentStageKey;
  final List<ApplicationStageState> stages;
  final List<StageHistoryEntry> stageHistory;
  final List<AuditLogEntry> auditLogs;
  final DateTime createdAt;

  const VisaApplication({
    required this.id,
    required this.caseCode,
    required this.clientId,
    required this.clientName,
    required this.clientEmail,
    required this.visaCategory,
    required this.destinationCountry,
    required this.assignedConsultantIds,
    required this.currentStageKey,
    required this.stages,
    required this.stageHistory,
    required this.auditLogs,
    required this.createdAt,
  });

  int get completedStageCount =>
      stages.where((s) => s.status == StageStatus.completed).length;

  double get progressRatio =>
      stages.isEmpty ? 0 : completedStageCount / stages.length;

  VisaApplication copyWith({
    List<String>? assignedConsultantIds,
    String? currentStageKey,
    List<ApplicationStageState>? stages,
    List<StageHistoryEntry>? stageHistory,
    List<AuditLogEntry>? auditLogs,
  }) {
    return VisaApplication(
      id: id,
      caseCode: caseCode,
      clientId: clientId,
      clientName: clientName,
      clientEmail: clientEmail,
      visaCategory: visaCategory,
      destinationCountry: destinationCountry,
      assignedConsultantIds: assignedConsultantIds ?? this.assignedConsultantIds,
      currentStageKey: currentStageKey ?? this.currentStageKey,
      stages: stages ?? this.stages,
      stageHistory: stageHistory ?? this.stageHistory,
      auditLogs: auditLogs ?? this.auditLogs,
      createdAt: createdAt,
    );
  }
}
