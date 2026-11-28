import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/notification_model.dart';
import '../../services/app_state.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final list = state.notificationsForCurrentUser;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notifications (${state.unreadNotificationCount} unread)',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppTheme.textPrimary,
                ),
              ),
              TextButton(
                onPressed: state.markAllNotificationsRead,
                child: const Text('Mark all read'),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'No alerts yet.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final n = list[i];
                    final isAlert =
                        n.type == NotificationType.apostilleSlotOpen ||
                        n.type == NotificationType.chatbotHandoff;
                    return InkWell(
                      onTap: () => state.markNotificationRead(n.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: n.isRead
                              ? AppTheme.white
                              : (isAlert
                                    ? AppTheme.warningTint.withValues(
                                        alpha: 0.55,
                                      )
                                    : AppTheme.maroonTint.withValues(
                                        alpha: 0.65,
                                      )),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: n.isRead
                                ? AppTheme.maroonBorder
                                : AppTheme.maroon.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: isAlert
                                  ? AppTheme.warningTint
                                  : AppTheme.maroonTint,
                              child: Icon(
                                _iconFor(n.type),
                                color: isAlert
                                    ? AppTheme.warning
                                    : AppTheme.maroon,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      if (!n.isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppTheme.maroon,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    n.body,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    DateFormat('MMM d, hh:mm a')
                                        .format(n.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  IconData _iconFor(NotificationType t) {
    return switch (t) {
      NotificationType.message => Icons.chat_bubble_outline_rounded,
      NotificationType.documentReview => Icons.fact_check_outlined,
      NotificationType.stageUpdate => Icons.timeline_rounded,
      NotificationType.appointment => Icons.event_available_outlined,
      NotificationType.apostilleSlotOpen => Icons.notifications_active_rounded,
      NotificationType.chatbotHandoff => Icons.support_agent_rounded,
      NotificationType.clientInvite => Icons.mark_email_read_outlined,
    };
  }
}
