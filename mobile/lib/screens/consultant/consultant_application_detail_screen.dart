import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../models/application_model.dart';
import '../../models/appointment_model.dart';
import '../../models/document_model.dart';
import '../../services/app_state.dart';
import '../shared/chat_screen.dart';
import '../shared/document_viewer_screen.dart';

class ConsultantApplicationDetailScreen extends StatefulWidget {
  final String applicationId;
  final int initialTab;

  const ConsultantApplicationDetailScreen({
    super.key,
    required this.applicationId,
    this.initialTab = 0,
  });

  @override
  State<ConsultantApplicationDetailScreen> createState() =>
      _ConsultantApplicationDetailScreenState();
}

class _ConsultantApplicationDetailScreenState
    extends State<ConsultantApplicationDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _aiNotesCtrl = TextEditingController();
  bool _publishReportToClient = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _aiNotesCtrl.dispose();
    super.dispose();
  }

  void _showStageUpdateDialog(
    BuildContext context,
    ApplicationStageState stage,
  ) {
    final noteCtrl = TextEditingController(text: stage.notes);
    StageStatus selectedStatus = stage.status;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Update ${stage.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<StageStatus>(
                initialValue: selectedStatus,
                decoration: const InputDecoration(labelText: 'Stage Status'),
                items: const [
                  DropdownMenuItem(
                    value: StageStatus.pending,
                    child: Text('Pending'),
                  ),
                  DropdownMenuItem(
                    value: StageStatus.inProgress,
                    child: Text('In Progress'),
                  ),
                  DropdownMenuItem(
                    value: StageStatus.completed,
                    child: Text('Completed'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedStatus = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Stage Notes (Visible to Client)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<AppState>().updateApplicationStage(
                  appId: widget.applicationId,
                  stageKey: stage.stageKey,
                  newStatus: selectedStatus,
                  note: noteCtrl.text,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save & Notify Client'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMultiConsultantDialog(BuildContext context, VisaApplication app) {
    final state = context.read<AppState>();
    final selected = Set<String>.from(app.assignedConsultantIds);

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Assign Multiple Consultants'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: state.consultants.map((c) {
              return CheckboxListTile(
                value: selected.contains(c.id),
                title: Text(c.fullName),
                subtitle: Text(c.specialization ?? ''),
                onChanged: (val) {
                  setDialogState(() {
                    if (val == true) {
                      selected.add(c.id);
                    } else if (selected.length > 1) {
                      selected.remove(c.id);
                    }
                  });
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                state.updateAssignedConsultants(app.id, selected.toList());
                Navigator.pop(ctx);
              },
              child: const Text('Update Team'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAppointmentDialog(BuildContext context, VisaApplication app) {
    final noteCtrl = TextEditingController(
      text: 'Embassy/MOFA appointment confirmed.',
    );
    AppointmentStatus status = AppointmentStatus.booked;
    DateTime pickedDate = DateTime.now().add(const Duration(days: 5));

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Coordinate Appointment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<AppointmentStatus>(
                initialValue: status,
                decoration: const InputDecoration(
                  labelText: 'Appointment Status',
                ),
                items: AppointmentStatus.values
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.name.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => status = v);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Date: ${DateFormat('MMM d, yyyy').format(pickedDate)}',
                ),
                trailing: const Icon(
                  Icons.calendar_today_rounded,
                  color: AppTheme.maroon,
                ),
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: pickedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setDialogState(() => pickedDate = d);
                },
              ),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<AppState>().saveAppointment(
                  appId: app.id,
                  title: '${app.destinationCountry} Embassy / Apostille',
                  status: status,
                  scheduledAt: pickedDate,
                  notes: noteCtrl.text,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final app = state.applications.cast<VisaApplication?>().firstWhere(
      (a) => a?.id == widget.applicationId,
      orElse: () => null,
    );

    if (app == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Case Workspace')),
        body: const Center(child: Text('Application not found.')),
      );
    }

    final docs = state.documentsForApplication(app.id);
    final aiReport = state.aiReportForApplication(app.id);
    final apostilleLogs = state.apostilleLogsForApplication(app.id);
    final appointments = state.appointmentsForApplication(app.id);

    if (aiReport != null && _aiNotesCtrl.text.isEmpty) {
      _aiNotesCtrl.text = aiReport.consultantEditedNotes;
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(app.clientName),
            Text(
              '${app.caseCode} • ${app.visaCategory} (${app.destinationCountry})',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.white,
          labelColor: AppTheme.white,
          unselectedLabelColor: AppTheme.white.withValues(alpha: 0.72),
          tabs: const [
            Tab(text: 'Workflow'),
            Tab(text: 'AI & Docs'),
            Tab(text: 'Chat'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: 7-Stage Workflow, Multi-Consultants, Appointments & Apostille 15-min AI
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Multi-Consultant Team Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Assigned Consultants',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _showMultiConsultantDialog(context, app),
                            icon: const Icon(Icons.group_add_rounded, size: 18),
                            label: const Text('Manage'),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: app.assignedConsultantIds.map((cid) {
                          final u = state.userById(cid);
                          return Chip(label: Text(u?.fullName ?? cid));
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Apostille 15-Min AI Check Automation Panel
              Card(
                color: AppTheme.maroonTint,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: AppTheme.maroon,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Apostille 15-Min AI Portal Monitor',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.maroonDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        apostilleLogs.isNotEmpty
                            ? apostilleLogs.first.message
                            : 'Monitoring apostille.mofa.gov.pk every 15 mins.',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: () => state.runApostillePortalCheck(
                              simulateSlotOpen: false,
                              targetAppId: app.id,
                            ),
                            child: const Text('Check Now'),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () => state.runApostillePortalCheck(
                              simulateSlotOpen: true,
                              targetAppId: app.id,
                            ),
                            child: const Text('Test Slot Open Alert'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Appointment Coordination
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.event_available_rounded,
                    color: AppTheme.maroon,
                  ),
                  title: Text(
                    appointments.isNotEmpty
                        ? appointments.first.title
                        : 'Appointment Not Scheduled',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    appointments.isNotEmpty
                        ? '${appointments.first.status.name.toUpperCase()} • ${appointments.first.notes}'
                        : 'Tap to coordinate Embassy / Apostille appointment',
                  ),
                  trailing: const Icon(
                    Icons.edit_calendar_rounded,
                    color: AppTheme.maroon,
                  ),
                  onTap: () => _showAppointmentDialog(context, app),
                ),
              ),
              const SizedBox(height: 16),

              const SectionHeader(
                title: '7-Stage Processing Workflow',
                subtitle: 'Tap any stage to update status & notify client',
              ),
              const SizedBox(height: 10),
              WorkflowStagesTimeline(
                stages: app.stages,
                isUrdu: state.isUrdu,
                onStageTap: (st) => _showStageUpdateDialog(context, st),
              ),
            ],
          ),

          // TAB 2: AI Cross-Document Consistency Report (Review + Edit + Approve) & Documents
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (aiReport != null) ...[
                Card(
                  color: aiReport.discrepancies.isNotEmpty
                      ? AppTheme.warningTint.withValues(alpha: 0.45)
                      : AppTheme.successTint.withValues(alpha: 0.45),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppTheme.maroon,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'AI Document Verification (Advisory)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppTheme.maroonDark,
                                ),
                              ),
                            ),
                            StatusPill(
                              label: aiReport.visibleToClient
                                  ? 'Published to Client'
                                  : 'Consultant Only',
                              bgColor: aiReport.visibleToClient
                                  ? AppTheme.successTint
                                  : AppTheme.white,
                              textColor: aiReport.visibleToClient
                                  ? AppTheme.success
                                  : AppTheme.maroon,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          aiReport.aiExplanation,
                          style: const TextStyle(fontSize: 13, height: 1.35),
                        ),
                        if (aiReport.discrepancies.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ...aiReport.discrepancies.map(
                            (d) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.danger),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${d.severity}: ${d.fieldName}',
                                    style: const TextStyle(
                                      color: AppTheme.danger,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    d.description,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const Divider(height: 20),
                        const Text(
                          'Consultant Review & Edit (Add / Edit Notes Before Approving)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _aiNotesCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Editable Consultant Feedback',
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Show approved review to Client',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          value: _publishReportToClient,
                          onChanged: (v) =>
                              setState(() => _publishReportToClient = v),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  state.submitConsultantAiReview(
                                    appId: app.id,
                                    editedConsultantNotes: _aiNotesCtrl.text,
                                    decision:
                                        AiReviewDecision.correctionRequested,
                                    publishToClient: _publishReportToClient,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Correction request published to client!',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Request Correction'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  state.submitConsultantAiReview(
                                    appId: app.id,
                                    editedConsultantNotes: _aiNotesCtrl.text,
                                    decision:
                                        AiReviewDecision.approvedForClient,
                                    publishToClient: _publishReportToClient,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Review approved & shared with client!',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Approve & Share'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SectionHeader(
                title: 'Client Uploaded Documents',
                subtitle: 'Tap any document to inspect OCR fields, versions & add voice feedback',
              ),
              const SizedBox(height: 10),
              if (docs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Client has not uploaded documents yet.'),
                  ),
                )
              else
                ...docs.map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.description_rounded,
                          color: AppTheme.maroon,
                        ),
                        title: Text(
                          d.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${d.latestVersion.fileName} (v${d.latestVersion.versionNumber})',
                        ),
                        trailing: StatusPill.forDocument(d.status),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  DocumentViewerScreen(documentId: d.id),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // TAB 3: Shared Multi-Consultant + Client Chat
          ApplicationChatScreen(applicationId: app.id, embedded: true),

          // TAB 4: Stage History & Audit Log (FR-45)
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionHeader(title: 'Stage Change History'),
              const SizedBox(height: 8),
              ...app.stageHistory.map(
                (h) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(
                      Icons.timeline_rounded,
                      color: AppTheme.maroon,
                    ),
                    title: Text(
                      '${h.stageTitle} → ${h.statusLabel}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${h.note}\nBy ${h.changedBy} • ${DateFormat('MMM d, hh:mm a').format(h.timestamp)}',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'System Audit Trail'),
              const SizedBox(height: 8),
              ...app.auditLogs.map(
                (a) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(
                      Icons.security_rounded,
                      color: AppTheme.textSecondary,
                    ),
                    title: Text(
                      a.action,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      '${a.details}\n${a.actorName} • ${DateFormat('MMM d, hh:mm a').format(a.timestamp)}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
