import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../services/app_state.dart';
import 'consultant_application_detail_screen.dart';

class ClientManagementScreen extends StatefulWidget {
  const ClientManagementScreen({super.key});

  @override
  State<ClientManagementScreen> createState() => _ClientManagementScreenState();
}

class _ClientManagementScreenState extends State<ClientManagementScreen> {
  String _search = '';
  String _categoryFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filtered = state.visibleApplications.where((app) {
      final matchesCat =
          _categoryFilter == 'All' || app.visaCategory == _categoryFilter;
      final q = _search.trim().toLowerCase();
      final matchesSearch =
          q.isEmpty ||
          app.clientName.toLowerCase().contains(q) ||
          app.caseCode.toLowerCase().contains(q) ||
          app.destinationCountry.toLowerCase().contains(q) ||
          app.clientEmail.toLowerCase().contains(q);
      return matchesCat && matchesSearch;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'Search client, case code, or EU country...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: ['All', ...AppConstants.visaCategories].map((cat) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: _categoryFilter == cat,
                  onSelected: (_) => setState(() => _categoryFilter = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'No matching client applications.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 84),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final app = filtered[i];
                    final client = state.userById(app.clientId);
                    final isActivated = client?.isActive ?? false;
                    final currentStage = app.stages.firstWhere(
                      (s) => s.stageKey == app.currentStageKey,
                      orElse: () => app.stages.first,
                    );

                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ConsultantApplicationDetailScreen(
                                applicationId: app.id,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppTheme.maroonTint,
                                    child: Text(
                                      app.clientName[0],
                                      style: const TextStyle(
                                        color: AppTheme.maroon,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          app.clientName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                        Text(
                                          '${app.caseCode} • ${app.visaCategory} • ${app.destinationCountry}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusPill(
                                    label: isActivated ? 'Active' : 'Invited',
                                    bgColor: isActivated
                                        ? AppTheme.successTint
                                        : AppTheme.warningTint,
                                    textColor: isActivated
                                        ? AppTheme.success
                                        : AppTheme.warning,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.timeline_rounded,
                                    size: 16,
                                    color: AppTheme.maroon,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Stage: ${currentStage.title}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.maroonDark,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${app.assignedConsultantIds.length} Consultant(s)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
