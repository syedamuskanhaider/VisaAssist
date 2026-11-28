import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/visa_logo.dart';
import '../../services/app_state.dart';
import '../shared/chat_screen.dart';
import '../shared/notifications_screen.dart';
import '../shared/profile_settings_screen.dart';
import 'chatbot_screen.dart';
import 'client_documents_screen.dart';
import 'client_home_screen.dart';

class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings(state.isUrdu);
    final app = state.selectedApplication;

    final pages = [
      ClientHomeScreen(
        onOpenDocuments: () => setState(() => _index = 1),
        onOpenChat: () => setState(() => _index = 2),
        onOpenChatbot: () => setState(() => _index = 3),
      ),
      const ClientDocumentsScreen(),
      app != null
          ? ApplicationChatScreen(applicationId: app.id, embedded: true)
          : const Center(child: Text('No application assigned yet.')),
      const ChatbotScreen(),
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
          Stack(
            children: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Notifications')),
                        body: const NotificationsScreen(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.notifications_none_rounded),
              ),
              if (state.unreadNotificationCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${state.unreadNotificationCount}',
                      style: const TextStyle(
                        color: AppTheme.maroonDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Profile & Settings',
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: s.myCase,
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_outlined),
            selectedIcon: const Icon(Icons.folder_rounded),
            label: s.documents,
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: const Icon(Icons.chat_bubble_rounded),
            label: s.chat,
          ),
          NavigationDestination(
            icon: const Icon(Icons.smart_toy_outlined),
            selectedIcon: const Icon(Icons.smart_toy_rounded),
            label: s.aiHelp,
          ),
        ],
      ),
    );
  }
}
