import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../services/app_state.dart';
import '../shared/chat_screen.dart';
import 'consultant_application_detail_screen.dart';

class ConsultantDashboardScreen extends StatelessWidget {
  final VoidCallback onOpenClients;

  const ConsultantDashboardScreen({super.key, required this.onOpenClients});

  String _formatCountdown(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings(state.isUrdu);
    final apps = state.visibleApplications;
    final handoffs = state.chatbotHandoffs.where((h) => !h.isResolved).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
      children: [
        // Welcome Header
        Text(
          s.text(
            'Welcome, ${state.currentUser?.fullName ?? "Consultant"}',
            'خوش آمدید، ${state.currentUser?.fullName ?? "کنسلٹنٹ"}',
          ),
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppTheme.maroonDark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          state.currentUser?.specialization ?? 'EU Visa Consultancy Team',
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),

        // 2x2 Summary Stats
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: s.text('Active Cases', 'فعال کیسز'),
                value: '${apps.length}',
                icon: Icons.folder_shared_rounded,
                onTap: onOpenClients,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: s.text('AI Reviews', 'اے آئی ریویو'),
                value: '${state.pendingAiReviewCount}',
                icon: Icons.fact_check_rounded,
                onTap: () {
                  if (apps.isNotEmpty) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ConsultantApplicationDetailScreen(
                          applicationId: apps.first.id,
                          initialTab: 1,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: s.text('Chatbot Escalations', 'چیٹ بوٹ الرٹس'),
                value: '${handoffs.length}',
                icon: Icons.support_agent_rounded,
                highlight: handoffs.isNotEmpty,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: s.text('Unread Alerts', 'نئی اطلاعات'),
                value: '${state.unreadNotificationCount}',
                icon: Icons.notifications_active_rounded,
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Apostille 15-Minute AI Appointment Monitor Card
        Container(
          padding: const EdgeInsets.all(16),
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
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppTheme.white,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.apostilleMonitor,
                      style: const TextStyle(
                        color: AppTheme.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                  Switch(
                    value: state.apostilleAutoMonitorEnabled,
                    onChanged: state.toggleApostilleAutoMonitor,
                    activeThumbColor: AppTheme.white,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Automatically checks MOFA Apostille website every 15 minutes and alerts you the moment appointment slots open.',
                style: TextStyle(
                  color: AppTheme.white.withValues(alpha: 0.9),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      state.apostilleAutoMonitorEnabled
                          ? 'Next check: ${_formatCountdown(state.secondsUntilNextApostilleCheck)}'
                          : 'Monitor Paused',
                      style: const TextStyle(
                        color: AppTheme.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        state.runApostillePortalCheck(simulateSlotOpen: false),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.white,
                    ),
                    child: const Text('Check Now'),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        state.runApostillePortalCheck(simulateSlotOpen: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.white,
                      foregroundColor: AppTheme.maroonDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    child: const Text(
                      'Simulate Slot Open',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Critical Chatbot Handoff Requests
        if (handoffs.isNotEmpty) ...[
          const SizedBox(height: 18),
          const SectionHeader(
            title: 'Critical Chatbot Escalations',
            subtitle: 'Clients needing human consultant guidance',
          ),
          const SizedBox(height: 8),
          ...handoffs.map(
            (h) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                color: AppTheme.warningTint.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.support_agent_rounded,
                            color: AppTheme.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              h.clientName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Text(
                            DateFormat('hh:mm a').format(h.createdAt),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '"${h.query}"',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        h.contextSummary,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => state.resolveHandoff(h.id),
                            child: const Text('Mark Resolved'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ApplicationChatScreen(
                                    applicationId: h.applicationId,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.reply_rounded, size: 17),
                            label: const Text('Reply in Chat'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],

        const SizedBox(height: 18),

        // Recent Cases
        SectionHeader(
          title: s.text('Active Visa Applications', 'جاری ویزا درخواستیں'),
          trailing: TextButton(
            onPressed: onOpenClients,
            child: const Text('View All'),
          ),
        ),
        const SizedBox(height: 8),
        ...apps.map((app) {
          final currentStage = app.stages.firstWhere(
            (st) => st.stageKey == app.currentStageKey,
            orElse: () => app.stages.first,
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.maroonTint,
                  child: Text(
                    app.clientName[0],
                    style: const TextStyle(
                      color: AppTheme.maroon,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  '${app.clientName} • ${app.destinationCountry}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${app.visaCategory} • Stage: ${currentStage.title}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: AppTheme.maroon,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ConsultantApplicationDetailScreen(
                        applicationId: app.id,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool highlight;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    this.highlight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlight ? AppTheme.warningTint : AppTheme.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: highlight ? AppTheme.warning : AppTheme.maroonBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppTheme.maroonTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppTheme.maroon, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.maroonDark,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
