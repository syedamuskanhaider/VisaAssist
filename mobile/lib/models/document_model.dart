enum DocumentStatus { uploaded, aiPreScreened, needsCorrection, approved }

enum AiReviewDecision { pendingConsultantReview, approvedForClient, correctionRequested }

class DocumentVersion {
  final int versionNumber;
  final String fileName;
  final String fileSizeLabel;
  final DateTime uploadedAt;
  final String uploadedBy;

  const DocumentVersion({
    required this.versionNumber,
    required this.fileName,
    required this.fileSizeLabel,
    required this.uploadedAt,
    required this.uploadedBy,
  });
}

class DocumentVoiceComment {
  final String id;
  final String authorName;
  final String authorRole; // Consultant / Client
  final int durationSeconds;
  final String transcript;
  final DateTime createdAt;

  const DocumentVoiceComment({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.durationSeconds,
    required this.transcript,
    required this.createdAt,
  });
}

class ExtractedDocFields {
  final String docType;
  final String docLabel;
  final String fullName;
  final String fatherOrSpouseName;
  final String dateOfBirth;
  final String identityNumber;
  final String issueOrExpiryDate;

  const ExtractedDocFields({
    required this.docType,
    required this.docLabel,
    required this.fullName,
    required this.fatherOrSpouseName,
    required this.dateOfBirth,
    required this.identityNumber,
    required this.issueOrExpiryDate,
  });
}

class DiscrepancyFinding {
  final String id;
  final String fieldName; // e.g. Name Spelling, Date of Birth, Issue Date
  final String severity; // HIGH, MEDIUM
  final String description;
  final List<String> affectedDocs;

  const DiscrepancyFinding({
    required this.id,
    required this.fieldName,
    required this.severity,
    required this.description,
    required this.affectedDocs,
  });
}

class AiVerificationReport {
  final String id;
  final String applicationId;
  final List<ExtractedDocFields> extractedFields;
  final List<DiscrepancyFinding> discrepancies;
  final String aiExplanation;
  final String consultantEditedNotes;
  final AiReviewDecision decision;
  final bool visibleToClient;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  const AiVerificationReport({
    required this.id,
    required this.applicationId,
    required this.extractedFields,
    required this.discrepancies,
    required this.aiExplanation,
    required this.consultantEditedNotes,
    required this.decision,
    required this.visibleToClient,
    this.reviewedBy,
    this.reviewedAt,
  });

  AiVerificationReport copyWith({
    List<ExtractedDocFields>? extractedFields,
    List<DiscrepancyFinding>? discrepancies,
    String? aiExplanation,
    String? consultantEditedNotes,
    AiReviewDecision? decision,
    bool? visibleToClient,
    String? reviewedBy,
    DateTime? reviewedAt,
  }) {
    return AiVerificationReport(
      id: id,
      applicationId: applicationId,
      extractedFields: extractedFields ?? this.extractedFields,
      discrepancies: discrepancies ?? this.discrepancies,
      aiExplanation: aiExplanation ?? this.aiExplanation,
      consultantEditedNotes: consultantEditedNotes ?? this.consultantEditedNotes,
      decision: decision ?? this.decision,
      visibleToClient: visibleToClient ?? this.visibleToClient,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }
}

class VisaDocument {
  final String id;
  final String applicationId;
  final String docType;
  final String title;
  final DocumentStatus status;
  final String? consultantFeedback;
  final bool feedbackApprovedForClient;
  final List<DocumentVersion> versions;
  final List<DocumentVoiceComment> voiceComments;
  final ExtractedDocFields? extractedFields;

  const VisaDocument({
    required this.id,
    required this.applicationId,
    required this.docType,
    required this.title,
    required this.status,
    this.consultantFeedback,
    this.feedbackApprovedForClient = false,
    required this.versions,
    this.voiceComments = const [],
    this.extractedFields,
  });

  DocumentVersion get latestVersion => versions.last;

  VisaDocument copyWith({
    DocumentStatus? status,
    String? consultantFeedback,
    bool? feedbackApprovedForClient,
    List<DocumentVersion>? versions,
    List<DocumentVoiceComment>? voiceComments,
    ExtractedDocFields? extractedFields,
  }) {
    return VisaDocument(
      id: id,
      applicationId: applicationId,
      docType: docType,
      title: title,
      status: status ?? this.status,
      consultantFeedback: consultantFeedback ?? this.consultantFeedback,
      feedbackApprovedForClient:
          feedbackApprovedForClient ?? this.feedbackApprovedForClient,
      versions: versions ?? this.versions,
      voiceComments: voiceComments ?? this.voiceComments,
      extractedFields: extractedFields ?? this.extractedFields,
    );
  }
}
