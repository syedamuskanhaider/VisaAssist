import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../services/app_state.dart';

class ClientHomeScreen extends StatelessWidget {
  final VoidCallback onOpenDocuments;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenChatbot;

  const ClientHomeScreen({
    super.key,
    required this.onOpenDocuments,
    required this.onOpenChat,
    required this.onOpenChatbot,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings(state.isUrdu);
    final app = state.selectedApplication;

    if (app == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your consultant has not created a visa application yet.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final currentStage = app.stages.firstWhere(
      (st) => st.stageKey == app.currentStageKey,
      orElse: () => app.stages.first,
    );
    final appointments = state.appointmentsForApplication(app.id);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Maroon Summary Banner Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.maroon, AppTheme.maroonDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      app.caseCode,
                      style: const TextStyle(
                        color: AppTheme.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    '${(app.progressRatio * 100).round()}% Complete',
                    style: const TextStyle(
                      color: AppTheme.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${app.visaCategory} • ${app.destinationCountry}',
                style: const TextStyle(
                  color: AppTheme.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.text(
                  'Current Stage: ${currentStage.title}',
                  'موجودہ مرحلہ: ${currentStage.urduTitle}',
                ),
                style: TextStyle(
                  color: AppTheme.white.withValues(alpha: 0.9),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: app.progressRatio.clamp(0.08, 1.0),
                  minHeight: 8,
                  backgroundColor: AppTheme.white.withValues(alpha: 0.22),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.white,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Quick Actions Row
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.upload_file_rounded,
                label: s.text('Upload Docs', 'دستاویزات'),
                onTap: onOpenDocuments,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.chat_rounded,
                label: s.text('Message', 'پیغام بھیجیں'),
                onTap: onOpenChat,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.smart_toy_rounded,
                label: s.text('AI Chatbot', 'اے آئی چیٹ'),
                onTap: onOpenChatbot,
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Assigned Consultants
        SectionHeader(
          title: s.text('Your Assigned Consultants', 'آپ کے کنسلٹنٹس'),
          subtitle: s.text(
            'Multiple specialists collaborate on your file',
            'آپ کی فائل پر ماہر کنسلٹنٹس کی ٹیم کام کر رہی ہے',
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: app.assignedConsultantIds.map((cid) {
            final consultant = state.userById(cid);
            return Chip(
              avatar: const CircleAvatar(
                backgroundColor: AppTheme.maroon,
                child: Icon(Icons.person, size: 15, color: AppTheme.white),
              ),
              label: Text(
                consultant?.fullName ?? cid,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 18),

        // Appointment Card
        if (appointments.isNotEmpty) ...[
          SectionHeader(
            title: s.text('Appointment Status', 'اپائنٹمنٹ کی صورتحال'),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        color: AppTheme.maroon,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appointments.first.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      StatusPill(
                        label: appointments.first.status.name.toUpperCase(),
                        bgColor: AppTheme.maroonTint,
                        textColor: AppTheme.maroon,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    appointments.first.scheduledAt != null
                        ? 'Scheduled: ${DateFormat('MMM d, yyyy • hh:mm a').format(appointments.first.scheduledAt!)}'
                        : appointments.first.notes,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],

        // 7-Stage Workflow Timeline
        SectionHeader(
          title: s.text(
            'Application Progress (7 Stages)',
            'درخواست کے 7 مراحل',
          ),
          subtitle: s.text(
            'Live tracking from File Checking to Completion',
            'فائل چیکنگ سے تکمیل تک مکمل اسٹیٹس',
          ),
        ),
        const SizedBox(height: 10),
        WorkflowStagesTimeline(stages: app.stages, isUrdu: state.isUrdu),

        const SizedBox(height: 18),

        // Stage History
        if (app.stageHistory.isNotEmpty) ...[
          SectionHeader(title: s.text('Recent Stage Updates', 'حالیہ اپ ڈیٹس')),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: app.stageHistory
                  .take(4)
                  .map(
                    (h) => ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.history_rounded,
                        color: AppTheme.maroon,
                      ),
                      title: Text(
                        '${h.stageTitle} • ${h.statusLabel}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${h.note} (${h.changedBy})'),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.maroonBorder),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.maroon, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
