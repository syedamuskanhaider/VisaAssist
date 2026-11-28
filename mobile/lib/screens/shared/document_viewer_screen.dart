import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../models/document_model.dart';
import '../../models/user_model.dart';
import '../../services/app_state.dart';

/// Shows Document Version History, OCR Fields, Advisory AI Report,
/// Consultant Edit & Approve controls, and Document Voice Comments (FR-11 to FR-23, FR-47).
class DocumentViewerScreen extends StatefulWidget {
  final String documentId;

  const DocumentViewerScreen({super.key, required this.documentId});

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  final _feedbackCtrl = TextEditingController();
  final _voiceTranscriptCtrl = TextEditingController();
  DocumentStatus? _selectedStatus;
  bool _publishToClient = true;

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    _voiceTranscriptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final isConsultant = user?.role == UserRole.consultant;

    VisaDocument? doc;
    for (final app in state.applications) {
      for (final d in state.documentsForApplication(app.id)) {
        if (d.id == widget.documentId) {
          doc = d;
          break;
        }
      }
    }

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document Details')),
        body: const Center(child: Text('Document not found.')),
      );
    }

    _selectedStatus ??= doc.status;
    if (_feedbackCtrl.text.isEmpty && doc.consultantFeedback != null) {
      _feedbackCtrl.text = doc.consultantFeedback!;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title),
        actions: [
          IconButton(
            tooltip: 'Download Latest Version',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Downloaded ${doc!.latestVersion.fileName} (v${doc.latestVersion.versionNumber}) via secure pre-signed URL',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Preview Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.maroonTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.description_rounded,
                          color: AppTheme.maroon,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.latestVersion.fileName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Version ${doc.latestVersion.versionNumber} • ${doc.latestVersion.fileSizeLabel}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusPill.forDocument(doc.status),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // OCR Extracted Fields
          if (doc.extractedFields != null) ...[
            const SectionHeader(
              title: 'OCR Extracted Fields',
              subtitle:
                  'Used for cross-document spelling & date consistency check',
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _FieldRow('Full Name', doc.extractedFields!.fullName),
                    _FieldRow(
                      'Father / Spouse',
                      doc.extractedFields!.fatherOrSpouseName,
                    ),
                    _FieldRow(
                      'Date of Birth',
                      doc.extractedFields!.dateOfBirth,
                    ),
                    _FieldRow(
                      'ID / Passport No.',
                      doc.extractedFields!.identityNumber,
                    ),
                    _FieldRow(
                      'Issue / Expiry Date',
                      doc.extractedFields!.issueOrExpiryDate,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Consultant Review & Edit Panel OR Client Approved Feedback View
          if (isConsultant) ...[
            const SectionHeader(
              title: 'Consultant Review & Edit Feedback',
              subtitle: 'Edit AI observations, add your notes, and approve for client',
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<DocumentStatus>(
                      initialValue: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Document Status',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: DocumentStatus.approved,
                          child: Text('Approved'),
                        ),
                        DropdownMenuItem(
                          value: DocumentStatus.needsCorrection,
                          child: Text('Needs Correction'),
                        ),
                        DropdownMenuItem(
                          value: DocumentStatus.aiPreScreened,
                          child: Text('AI Pre-Screened (Pending)'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedStatus = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _feedbackCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Consultant Review Notes (Editable)',
                        hintText: 'Add or edit feedback on spelling, dates, or attestation...',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Show this review to Client',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      value: _publishToClient,
                      onChanged: (v) => setState(() => _publishToClient = v),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        state.reviewSingleDocument(
                          docId: doc!.id,
                          newStatus: _selectedStatus ?? DocumentStatus.approved,
                          consultantFeedback: _feedbackCtrl.text,
                          visibleToClient: _publishToClient,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Document review saved & client notified!',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Approve Review & Save'),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SectionHeader(
              title: 'Consultant Review & Feedback',
              subtitle: 'Verified remarks approved by your assigned consultant',
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child:
                    doc.feedbackApprovedForClient &&
                        (doc.consultantFeedback ?? '').isNotEmpty
                    ? Text(
                        doc.consultantFeedback!,
                        style: const TextStyle(fontSize: 14, height: 1.4),
                      )
                    : const Text(
                        'Your uploaded document is queued for consultant review.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Document Voice Comments (FR-47)
          const SectionHeader(
            title: 'Document Voice Comments',
            subtitle: 'Record or listen to voice feedback on this document',
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (doc.voiceComments.isEmpty)
                    const Text(
                      'No voice comments on this file yet.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    )
                  else
                    ...doc.voiceComments.map(
                      (vc) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.maroonTint.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${vc.authorName} (${vc.authorRole}) • ${DateFormat('MMM d, hh:mm a').format(vc.createdAt)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.maroonDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            VoiceNotePlayer(
                              durationSeconds: vc.durationSeconds,
                              caption: vc.transcript,
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _voiceTranscriptCtrl,
                          decoration: const InputDecoration(
                            hintText:
                                'Optional note/summary for voice comment...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          final note = _voiceTranscriptCtrl.text.trim();
                          state.addDocumentVoiceComment(
                            docId: doc!.id,
                            durationSeconds: 11,
                            transcript: note.isNotEmpty
                                ? note
                                : 'Voice feedback regarding ${doc.title}',
                          );
                          _voiceTranscriptCtrl.clear();
                        },
                        icon: const Icon(Icons.mic_rounded, size: 18),
                        label: const Text('Add Voice'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Version History (FR-16)
          const SectionHeader(
            title: 'Version History',
            subtitle: 'Previous uploads retained automatically',
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: doc.versions.reversed
                  .map(
                    (v) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.maroonTint,
                        child: Text(
                          'v${v.versionNumber}',
                          style: const TextStyle(
                            color: AppTheme.maroon,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      title: Text(
                        v.fileName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        'By ${v.uploadedBy} • ${DateFormat('MMM d, yyyy hh:mm a').format(v.uploadedAt)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        v.fileSizeLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final String label;
  final String value;

  const _FieldRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
