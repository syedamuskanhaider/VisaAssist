import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/notification_model.dart';
import '../../services/app_state.dart';
import '../theme/app_theme.dart';

/// Real-time mobile top notification banner overlay whenever messages,
/// stage updates, Apostille slot alerts, or chatbot escalations fire.
class RealTimeNotificationOverlay extends StatelessWidget {
  final Widget child;

  const RealTimeNotificationOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final banner = state.activeBannerNotification;
    final user = state.currentUser;

    // Show banner only if user is signed in and matches recipient
    final shouldShow =
        banner != null &&
        user != null &&
        (banner.recipientRole == 'ALL' ||
            banner.recipientUserId == user.id ||
            (banner.recipientRole ==
                    (user.role.name == 'consultant'
                        ? 'CONSULTANT'
                        : 'CLIENT') &&
                banner.recipientUserId == null));

    return Stack(
      children: [
        child,
        if (shouldShow)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(16),
              color: banner.type == NotificationType.apostilleSlotOpen
                  ? AppTheme.success
                  : AppTheme.maroonDark,
              child: InkWell(
                onTap: () => state.dismissBanner(),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _iconForType(banner.type),
                          color: AppTheme.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              banner.title,
                              style: const TextStyle(
                                color: AppTheme.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              banner.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.white.withValues(alpha: 0.9),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppTheme.white,
                          size: 18,
                        ),
                        onPressed: () => state.dismissBanner(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  IconData _iconForType(NotificationType type) {
    return switch (type) {
      NotificationType.message => Icons.chat_bubble_rounded,
      NotificationType.documentReview => Icons.fact_check_rounded,
      NotificationType.stageUpdate => Icons.timeline_rounded,
      NotificationType.appointment => Icons.event_available_rounded,
      NotificationType.apostilleSlotOpen => Icons.notifications_active_rounded,
      NotificationType.chatbotHandoff => Icons.support_agent_rounded,
      NotificationType.clientInvite => Icons.mark_email_read_rounded,
    };
  }
}
