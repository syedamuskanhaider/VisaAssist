import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/visa_logo.dart';
import '../../services/app_state.dart';
import '../shared/chat_screen.dart';
import '../shared/notifications_screen.dart';
import '../shared/profile_settings_screen.dart';
import 'client_management_screen.dart';
import 'consultant_dashboard_screen.dart';
import 'create_client_application_sheet.dart';

class ConsultantShell extends StatefulWidget {
  const ConsultantShell({super.key});

  @override
  State<ConsultantShell> createState() => _ConsultantShellState();
}

class _ConsultantShellState extends State<ConsultantShell> {
  int _index = 0;

  void _openCreateClient() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CreateClientApplicationSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings(state.isUrdu);

    final pages = [
      ConsultantDashboardScreen(
        onOpenClients: () => setState(() => _index = 1),
      ),
      const ClientManagementScreen(),
      const _ConsultantMessagesHub(),
      const NotificationsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: const VisaLogo(size: 34, showWordmark: true, lightText: true),
        actions: [
          IconButton(
            tooltip: 'Switch English / اردو',
            onPressed: state.toggleLanguage,
            icon: const Icon(Icons.translate_rounded),
          ),
          IconButton(
            tooltip: 'Profile & Backend Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileSettingsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: pages[_index],
      floatingActionButton: _index <= 1
          ? FloatingActionButton.extended(
              onPressed: _openCreateClient,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(s.addClient),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: s.dashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline_rounded),
            selectedIcon: const Icon(Icons.people_rounded),
            label: s.clients,
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: const Icon(Icons.chat_bubble_rounded),
            label: s.messages,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.unreadNotificationCount > 0,
              label: Text('${state.unreadNotificationCount}'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
            selectedIcon: const Icon(Icons.notifications_rounded),
            label: s.alerts,
          ),
        ],
      ),
    );
  }
}

class _ConsultantMessagesHub extends StatelessWidget {
  const _ConsultantMessagesHub();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final apps = state.visibleApplications;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: apps.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final app = apps[i];
        final msgs = state.messagesForApplication(app.id);
        final lastMsg = msgs.isNotEmpty ? msgs.last : null;

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: AppTheme.maroonTint,
              child: Text(
                app.clientName.isNotEmpty ? app.clientName[0] : 'C',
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
              lastMsg != null
                  ? '${lastMsg.senderName}: ${lastMsg.text}'
                  : 'No messages yet',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.maroon,
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ApplicationChatScreen(applicationId: app.id),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
