import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../services/app_state.dart';

/// Shared In-App AI Visa Chatbot identical for all clients (FR-34 to FR-39).
/// Answers general questions and notifies/hands off critical or case-specific queries to consultants.
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    context.read<AppState>().sendChatbotQuery(text);
    if (preset == null) _ctrl.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messages = state.chatbotHistory;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          color: AppTheme.maroonTint,
          child: const Row(
            children: [
              Icon(Icons.smart_toy_rounded, color: AppTheme.maroon, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'General Visa Info AI • Critical queries auto-notify your consultant',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.maroonDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(14),
            itemCount: messages.length,
            itemBuilder: (_, i) {
              final m = messages[i];
              return Align(
                alignment: m.isUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 330),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: m.isUser ? AppTheme.maroon : AppTheme.white,
                    borderRadius: BorderRadius.circular(16),
                    border: m.isUser
                        ? null
                        : Border.all(
                            color: m.requiresConsultantHandoff
                                ? AppTheme.warning
                                : AppTheme.maroonBorder,
                          ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.text,
                        style: TextStyle(
                          color: m.isUser
                              ? AppTheme.white
                              : AppTheme.textPrimary,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      if (!m.isUser && m.requiresConsultantHandoff) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: m.handedOff
                                ? AppTheme.successTint
                                : AppTheme.warningTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                m.handedOff
                                    ? Icons.notifications_active_rounded
                                    : Icons.support_agent_rounded,
                                size: 17,
                                color: m.handedOff
                                    ? AppTheme.success
                                    : AppTheme.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  m.handedOff
                                      ? 'Consultant notified with your query & case context.'
                                      : 'Needs Consultant Attention',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!m.handedOff)
                                TextButton(
                                  onPressed: () =>
                                      state.handOffChatbotToConsultant(m.id),
                                  child: const Text('Notify'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children:
                [
                      'EU Study Visa requirements?',
                      'How does Apostille & MOFA work?',
                      'Required personal documents?',
                      'Urgent: spelling mistake in my Birth Certificate!',
                    ]
                    .map(
                      (q) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            q,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () => _send(q),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: const BoxDecoration(
              color: AppTheme.white,
              border: Border(top: BorderSide(color: AppTheme.maroonBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: state.isUrdu
                          ? 'ویزا سے متعلق عمومی سوال پوچھیں...'
                          : 'Ask a general visa question...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppTheme.maroon,
                  child: IconButton(
                    icon: const Icon(
                      Icons.send_rounded,
                      color: AppTheme.white,
                      size: 19,
                    ),
                    onPressed: () => _send(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
