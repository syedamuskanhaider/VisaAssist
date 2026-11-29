import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/visa_logo.dart';
import '../../services/app_state.dart';
import '../client/client_shell.dart';

/// Client activates account via consultant-sent email link/token + OTP & sets password (FR-05, FR-06).
class ClientActivationScreen extends StatefulWidget {
  const ClientActivationScreen({super.key});

  @override
  State<ClientActivationScreen> createState() => _ClientActivationScreenState();
}

class _ClientActivationScreenState extends State<ClientActivationScreen> {
  final _tokenOrEmailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _tokenOrEmailCtrl.dispose();
    _otpCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    if (_passwordCtrl.text.trim() != _confirmCtrl.text.trim()) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    final state = context.read<AppState>();
    final err = await state.activateClientAccount(
      emailOrToken: _tokenOrEmailCtrl.text,
      otp: _otpCtrl.text,
      newPassword: _passwordCtrl.text,
    );
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ClientShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final emails = state.sentInvitationEmails;

    return Scaffold(
      appBar: AppBar(title: const Text('Activate Client Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: VisaLogo(size: 54, showWordmark: true)),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Verify Invitation & Set Password',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.maroonDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Enter the invitation email/token and 6-digit OTP sent to your email by your consultant, then choose your password.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _tokenOrEmailCtrl,
                          decoration: const InputDecoration(
                            labelText:
                                'Client Email or Invite Token (e.g. VA-2099)',
                            prefixIcon: Icon(Icons.link_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _otpCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: '6-Digit Verification OTP',
                            prefixIcon: Icon(Icons.pin_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Create Password (min 6 chars)',
                            prefixIcon: Icon(Icons.lock_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _confirmCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Confirm Password',
                            prefixIcon: Icon(Icons.lock_reset_rounded),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: AppTheme.danger,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _activate,
                          icon: const Icon(Icons.verified_user_rounded),
                          label: const Text('Activate Account & Sign In'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (emails.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.maroonTint,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.maroonBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.email_rounded,
                              color: AppTheme.maroon,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Dispatched Email Invitations (Tap to Autofill)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.maroonDark,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...emails.map(
                          (mail) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () {
                                _tokenOrEmailCtrl.text = mail['email']!;
                                _otpCtrl.text = mail['otp']!;
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.maroonBorder,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${mail['clientName']} (${mail['to']})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    Text(
                                      'Token: ${mail['token']}  •  OTP: ${mail['otp']}  •  Case: ${mail['caseCode']}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.maroon,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
