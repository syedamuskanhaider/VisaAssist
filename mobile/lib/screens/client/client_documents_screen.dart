import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../models/document_model.dart';
import '../../services/app_state.dart';
import '../shared/document_viewer_screen.dart';

class ClientDocumentsScreen extends StatelessWidget {
  const ClientDocumentsScreen({super.key});

  Future<void> _showUploadSheet(
    BuildContext context,
    String appId,
    RequiredDocSpec spec,
  ) async {
    final state = context.read<AppState>();
    final nameCtrl = TextEditingController(
      text: state.selectedApplication?.clientName ?? '',
    );
    final dobCtrl = TextEditingController(text: '1999-05-14');
    String selectedFileName = '${spec.docType.toLowerCase()}_scan.pdf';
    String selectedSize = '1.2 MB';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Upload ${spec.label}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.maroonDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                spec.description,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final f = await FilePicker.pickFile(
                      type: FileType.custom,
                      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                    );
                    if (f != null) {
                      final bytes = await f.length() ?? 350 * 1024;
                      final kb = (bytes / 1024).round();
                      setModalState(() {
                        selectedFileName = f.name;
                        selectedSize = '${kb < 1 ? 350 : kb} KB';
                      });
                    }
                  } catch (_) {}
                },
                icon: const Icon(Icons.attach_file_rounded),
                label: Text('Choose File ($selectedFileName)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Name printed on document (for OCR test)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dobCtrl,
                decoration: const InputDecoration(
                  labelText: 'Date of Birth on document (YYYY-MM-DD)',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  state.uploadClientDocument(
                    appId: appId,
                    docType: spec.docType,
                    docTitle: spec.label,
                    fileName: selectedFileName,
                    fileSizeLabel: selectedSize,
                    simulatedNameOnDoc: nameCtrl.text,
                    simulatedDobOnDoc: dobCtrl.text,
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${spec.label} uploaded & sent to AI + Consultant review!',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.cloud_upload_rounded),
                label: const Text('Submit Document'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings(state.isUrdu);
    final app = state.selectedApplication;

    if (app == null) {
      return const Center(child: Text('No active application found.'));
    }

    final docs = state.documentsForApplication(app.id);
    final aiReport = state.aiReportForApplication(app.id);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Consultant-approved verification feedback (only visible after consultant approves!)
        if (aiReport != null && aiReport.visibleToClient) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: aiReport.decision == AiReviewDecision.approvedForClient
                  ? AppTheme.successTint
                  : AppTheme.warningTint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: aiReport.decision == AiReviewDecision.approvedForClient
                    ? AppTheme.success
                    : AppTheme.warning,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      aiReport.decision == AiReviewDecision.approvedForClient
                          ? Icons.verified_rounded
                          : Icons.rate_review_rounded,
                      color:
                          aiReport.decision ==
                              AiReviewDecision.approvedForClient
                          ? AppTheme.success
                          : AppTheme.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        aiReport.decision == AiReviewDecision.approvedForClient
                            ? 'Consultant Approved File Review'
                            : 'Consultant Review & Correction Note',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  aiReport.consultantEditedNotes,
                  style: const TextStyle(fontSize: 13, height: 1.35),
                ),
                if (aiReport.reviewedBy != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Reviewed by ${aiReport.reviewedBy}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        SectionHeader(
          title: s.text('Required Document Checklist', 'ضروری دستاویزات'),
          subtitle: s.text(
            'Birth Certificate, Nikkah Nama, FRC, ID Card & Passport',
            'پیدائش سرٹیفکیٹ، نکاح نامہ، ایف آر سی، شناختی کارڈ اور پاسپورٹ',
          ),
        ),
        const SizedBox(height: 12),

        ...AppConstants.requiredDocuments.map((spec) {
          VisaDocument? uploaded;
          for (final d in docs) {
            if (d.docType == spec.docType) {
              uploaded = d;
              break;
            }
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: uploaded != null
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                DocumentViewerScreen(documentId: uploaded!.id),
                          ),
                        );
                      }
                    : () => _showUploadSheet(context, app.id, spec),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.maroonTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              uploaded != null
                                  ? Icons.description_rounded
                                  : Icons.upload_file_rounded,
                              color: AppTheme.maroon,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.isUrdu ? spec.urduLabel : spec.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  uploaded != null
                                      ? '${uploaded.latestVersion.fileName} (v${uploaded.latestVersion.versionNumber})'
                                      : spec.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (uploaded != null)
                            StatusPill.forDocument(uploaded.status)
                          else
                            ElevatedButton(
                              onPressed: () =>
                                  _showUploadSheet(context, app.id, spec),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              child: const Text(
                                'Upload',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                      if (uploaded != null &&
                          uploaded.feedbackApprovedForClient &&
                          (uploaded.consultantFeedback ?? '').isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color:
                                uploaded.status ==
                                    DocumentStatus.needsCorrection
                                ? AppTheme.dangerTint
                                : AppTheme.successTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            uploaded.consultantFeedback!,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                      if (uploaded != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => DocumentViewerScreen(
                                      documentId: uploaded!.id,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 16,
                              ),
                              label: const Text('Details & Voice Notes'),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  _showUploadSheet(context, app.id, spec),
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('Upload New Version'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
