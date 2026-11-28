import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/visa_logo.dart';
import '../../models/user_model.dart';
import '../../services/app_state.dart';
import '../auth/login_screen.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late final TextEditingController _backendCtrl;
  late final TextEditingController _aiCtrl;
  String? _healthStatus;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().apiConfig;
    _backendCtrl = TextEditingController(text: cfg.backendBaseUrl);
    _aiCtrl = TextEditingController(text: cfg.aiServiceBaseUrl);
  }

  @override
  void dispose() {
    _backendCtrl.dispose();
    _aiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Environment Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const VisaLogo(size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'Guest',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.maroonDark,
                          ),
                        ),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.maroonTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user?.role == UserRole.consultant
                                ? 'Visa Consultant'
                                : 'Visa Applicant (Client)',
                            style: const TextStyle(
                              color: AppTheme.maroon,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Urdu Interface Mode (اردو)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Switch key labels & chatbot replies between English and Urdu',
                  ),
                  value: state.isUrdu,
                  onChanged: (_) => state.toggleLanguage(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'Apostille 15-Min AI Slot Monitor',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Automatically check MOFA Apostille portal every 15 minutes',
                  ),
                  value: state.apostilleAutoMonitorEnabled,
                  onChanged: state.toggleApostilleAutoMonitor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Backend & AI Service Connection',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppTheme.maroonDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Connects to Node.js/Express + Socket.IO + PostgreSQL backend and Python FastAPI AI service when running locally.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _backendCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Node.js Backend URL',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _aiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'FastAPI AI Service URL',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            state.apiConfig.backendBaseUrl = _backendCtrl.text
                                .trim();
                            state.apiConfig.aiServiceBaseUrl = _aiCtrl.text
                                .trim();
                            final ok = await state.apiClient
                                .checkBackendHealth();
                            setState(() {
                              _healthStatus = ok
                                  ? 'Connected to Node.js backend!'
                                  : 'Backend offline — running in Built-in Interactive Mode.';
                            });
                          },
                          child: const Text('Test Backend Health'),
                        ),
                      ),
                    ],
                  ),
                  if (_healthStatus != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _healthStatus!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.maroon,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              state.logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
