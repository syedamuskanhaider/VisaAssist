import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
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

  void _submit() {
    if (_nameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter client name and email.')),
      );
      return;
    }

    final invite = context.read<AppState>().createClientAndApplication(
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

    Navigator.pop(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mark_email_read_rounded, color: AppTheme.maroon),
            SizedBox(width: 8),
            Expanded(child: Text('Client Added & Email Sent')),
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

    return Padding(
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
            const SizedBox(height: 14),
            const Text(
              'Assign Consultants (Multi-Consultant Support)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: consultants.map((c) {
                final selected = _selectedConsultants.contains(c.id);
                return FilterChip(
                  label: Text(c.fullName),
                  selected: selected,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedConsultants.add(c.id);
                      } else if (_selectedConsultants.length > 1) {
                        _selectedConsultants.remove(c.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded),
              label: const Text('Create Client & Send Login Email'),
            ),
          ],
        ),
      ),
    );
  }
}
