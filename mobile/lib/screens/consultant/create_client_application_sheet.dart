import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../screens/auth/login_screen.dart';
import '../../services/app_state.dart';

/// Consultant creates client profile, selects Visa Category + EU Country,
/// assigns multiple consultants, and dispatches invitation email with login link & OTP.
class CreateClientApplicationSheet extends StatefulWidget {
  const CreateClientApplicationSheet({super.key});

  @override
  State<CreateClientApplicationSheet> createState() =>
      _CreateClientApplicationSheetState();
}

class _CreateClientApplicationSheetState
    extends State<CreateClientApplicationSheet> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cnicCtrl = TextEditingController();
  final _passportCtrl = TextEditingController();

  String _visaCategory = AppConstants.visaCategories.first;
  String _country = AppConstants.euDestinationCountries.first;
  final Set<String> _selectedConsultants = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final me = context.read<AppState>().currentUser;
    if (me != null) _selectedConsultants.add(me.id);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cnicCtrl.dispose();
    _passportCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter client name and email.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final invite = await context.read<AppState>().createClientAndApplication(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      phone: _phoneCtrl.text.isEmpty ? '+92 300 0000000' : _phoneCtrl.text,
      cnicNumber: _cnicCtrl.text.isEmpty ? '34201-0000000-1' : _cnicCtrl.text,
      passportNumber: _passportCtrl.text.isEmpty
          ? 'PK0000000'
          : _passportCtrl.text,
      visaCategory: _visaCategory,
      destinationCountry: _country,
      assignedConsultantIds: _selectedConsultants.toList(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    // ── Error from backend ──────────────────────────────────────────────────
    if (invite.containsKey('error')) {
      // Session expired → go back to login
      if (invite['sessionExpired'] == 'true') {
        Navigator.pop(context); // close sheet
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Colors.red),
              SizedBox(width: 8),
              Expanded(child: Text('Failed to Add Client')),
            ],
          ),
          content: Text(invite['error'] ?? 'Unknown error occurred.'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    // ── Success ─────────────────────────────────────────────────────────────
    Navigator.pop(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mark_email_read_rounded, color: AppTheme.maroon),
            SizedBox(width: 8),
            Expanded(child: Text('Client Added & Saved to Database')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Case Code: ${invite['caseCode']}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('Email sent to: ${invite['email']}'),
            const SizedBox(height: 6),
            Text('Activation Token: ${invite['token']}'),
            Text(
              '6-Digit OTP: ${invite['otp']}',
              style: const TextStyle(
                color: AppTheme.maroon,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Link: ${invite['link']}',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final consultants = context.watch<AppState>().consultants;
    final screenHeight = MediaQuery.of(context).size.height;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            const Text(
              'Add Client & Create Visa Case',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.maroonDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'An activation link & OTP will be emailed to the client so they can set their password.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Client Full Name *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Client Email Address *',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _passportCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Passport No.',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cnicCtrl,
              decoration: const InputDecoration(
                labelText: 'CNIC / ID Card No.',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _visaCategory,
                    decoration: const InputDecoration(
                      labelText: 'Visa Category',
                    ),
                    items: AppConstants.visaCategories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _visaCategory = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _country,
                    decoration: const InputDecoration(labelText: 'EU Country'),
                    items: AppConstants.euDestinationCountries
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _country = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Assign Consultants (Select who can access this client)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            const Text(
              'Only assigned consultants will be able to view and manage this client case.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),

            // Dropdown list containing all registered consultants
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: null,
              decoration: const InputDecoration(
                labelText: 'Add Consultant to Case',
                prefixIcon: Icon(Icons.person_add_alt_1_outlined),
                hintText: 'Choose from registered consultants...',
              ),
              items: consultants.map((c) {
                final isAlreadyAssigned = _selectedConsultants.contains(c.id);
                final specLabel = (c.specialization?.isNotEmpty == true)
                    ? c.specialization!
                    : c.email;
                return DropdownMenuItem<String>(
                  value: c.id,
                  child: Row(
                    children: [
                      Icon(
                        isAlreadyAssigned
                            ? Icons.check_circle_rounded
                            : Icons.person_outline_rounded,
                        size: 18,
                        color: isAlreadyAssigned
                            ? AppTheme.maroon
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${c.fullName} ($specLabel)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: isAlreadyAssigned
                                ? FontWeight.w700
                                : FontWeight.normal,
                            color: isAlreadyAssigned
                                ? AppTheme.maroon
                                : AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (consultantId) {
                if (consultantId != null) {
                  setState(() {
                    _selectedConsultants.add(consultantId);
                  });
                }
              },
            ),

            const SizedBox(height: 10),

            // Visual tags for assigned consultants with remove option
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _selectedConsultants.map((id) {
                final consultant = consultants.firstWhere(
                  (c) => c.id == id,
                  orElse: () => AppUser(
                    id: id,
                    fullName: 'Consultant',
                    email: '',
                    role: UserRole.consultant,
                    phone: '',
                  ),
                );
                return Chip(
                  avatar: CircleAvatar(
                    backgroundColor: AppTheme.maroon,
                    child: Text(
                      consultant.fullName.isNotEmpty
                          ? consultant.fullName[0].toUpperCase()
                          : 'C',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  label: Text(consultant.fullName),
                  deleteIcon: _selectedConsultants.length > 1
                      ? const Icon(Icons.close_rounded, size: 16)
                      : null,
                  onDeleted: _selectedConsultants.length > 1
                      ? () {
                          setState(() {
                            _selectedConsultants.remove(id);
                          });
                        }
                      : null,
                  backgroundColor: AppTheme.maroonTint,
                  labelStyle: const TextStyle(
                    color: AppTheme.maroonDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _submit,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_isLoading ? 'Saving to Database...' : 'Create Client & Send Login Email'),
            ),
          ],
        ),
      ),
    ),
  );
}
}
