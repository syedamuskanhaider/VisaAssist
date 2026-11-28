import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../models/application_model.dart';
import '../../models/message_model.dart';
import '../../services/app_state.dart';

/// Application-specific real-time chat supporting English, Urdu (اردو),
/// Voice Notes, File Attachments, Multi-Consultant participation & Read Status.
class ApplicationChatScreen extends StatefulWidget {
  final String applicationId;
  final bool embedded;

  const ApplicationChatScreen({
    super.key,
    required this.applicationId,
    this.embedded = false,
  });

  @override
  State<ApplicationChatScreen> createState() => _ApplicationChatScreenState();
}

class _ApplicationChatScreenState extends State<ApplicationChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _composeUrdu = false;
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().markConversationRead(widget.applicationId);
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _sendText() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    context.read<AppState>().sendChatMessage(
      appId: widget.applicationId,
      type: MessageType.text,
      text: text,
      language: _composeUrdu ? 'UR' : 'EN',
    );
    _msgCtrl.clear();
    _scrollToBottom();
  }

  Future<void> _pickAndSendFile() async {
    String fileName = 'Document_Attachment.pdf';
    String sizeLabel = '640 KB';
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );
      if (file == null) return;
      fileName = file.name;
      final bytes = await file.length() ?? 120 * 1024;
      final kb = (bytes / 1024).round();
      sizeLabel = kb >= 1024
          ? '${(kb / 1024).toStringAsFixed(1)} MB'
          : '${kb < 1 ? 120 : kb} KB';
    } catch (_) {
      // Fallback if desktop dialog cancelled or unsupported in test harness
      return;
    }

    if (!mounted) return;
    context.read<AppState>().sendChatMessage(
      appId: widget.applicationId,
      type: MessageType.file,
      text: _composeUrdu
          ? 'فائل منسلک کی گئی: $fileName'
          : 'Shared file: $fileName',
      language: _composeUrdu ? 'UR' : 'EN',
      attachmentName: fileName,
      attachmentSize: sizeLabel,
    );
    _scrollToBottom();
  }

  void _toggleVoiceRecording() {
    if (!_isRecording) {
      setState(() {
        _isRecording = true;
        _recordSeconds = 1;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
      return;
    }

    _recordTimer?.cancel();
    final duration = _recordSeconds.clamp(2, 120);
    setState(() {
      _isRecording = false;
      _recordSeconds = 0;
    });

    context.read<AppState>().sendChatMessage(
      appId: widget.applicationId,
      type: MessageType.voice,
      text: _composeUrdu
          ? 'آواز کا پیغام (اردو وائس نوٹ)'
          : 'Voice note recorded in application thread',
      language: _composeUrdu ? 'UR' : 'EN',
      voiceDurationSec: duration,
    );
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messages = state.messagesForApplication(widget.applicationId);
    final app = state.applications.cast<VisaApplication?>().firstWhere(
      (a) => a?.id == widget.applicationId,
      orElse: () => null,
    );
    final currentUserId = state.currentUser?.id ?? '';

    final body = Column(
      children: [
        // Participants & Shared Thread Banner
        if (app != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            color: AppTheme.maroonTint,
            child: Row(
              children: [
                const Icon(
                  Icons.groups_rounded,
                  size: 17,
                  color: AppTheme.maroon,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${app.caseCode} • ${app.clientName} & ${app.assignedConsultantIds.length} Consultant(s)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.maroonDark,
                    ),
                  ),
                ),
                ChoiceChip(
                  label: Text(_composeUrdu ? 'اردو' : 'EN'),
                  selected: _composeUrdu,
                  onSelected: (v) => setState(() => _composeUrdu = v),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),

        // Messages List
        Expanded(
          child: messages.isEmpty
              ? const Center(
                  child: Text(
                    'No messages yet. Start communicating in English, Urdu, Voice or Files.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final m = messages[i];
                    final isMine = m.senderId == currentUserId;
                    return _ChatBubble(message: m, isMine: isMine);
                  },
                ),
        ),

        // Quick Urdu / English helper chips
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children:
                (_composeUrdu
                        ? const [
                            'السلام علیکم، براہ کرم دستاویز چیک کر لیں',
                            'جی بالکل، میں ابھی اپ لوڈ کر رہا ہوں',
                            'اپوسٹیل اپائنٹمنٹ کی تصدیق ہو گئی ہے',
                          ]
                        : const [
                            'Please check the updated document',
                            'Received, reviewing now',
                            'Apostille update shared',
                          ])
                    .map(
                      (phrase) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            phrase,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          onPressed: () {
                            _msgCtrl.text = phrase;
                          },
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),

        // Recording Banner if active
        if (_isRecording)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.dangerTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.mic_rounded, color: AppTheme.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recording Voice Note... 0:${_recordSeconds.toString().padLeft(2, '0')} (Tap send/mic to finish)',
                    style: const TextStyle(
                      color: AppTheme.danger,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _toggleVoiceRecording,
                  child: const Text('Send Voice'),
                ),
              ],
            ),
          ),

        // Input Composer
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            decoration: const BoxDecoration(
              color: AppTheme.white,
              border: Border(top: BorderSide(color: AppTheme.maroonBorder)),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Attach File / Document',
                  onPressed: _pickAndSendFile,
                  icon: const Icon(
                    Icons.attach_file_rounded,
                    color: AppTheme.maroon,
                  ),
                ),
                IconButton(
                  tooltip: _isRecording
                      ? 'Stop & Send Voice'
                      : 'Record Voice Note',
                  onPressed: _toggleVoiceRecording,
                  icon: Icon(
                    _isRecording
                        ? Icons.stop_circle_rounded
                        : Icons.mic_none_rounded,
                    color: _isRecording ? AppTheme.danger : AppTheme.maroon,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    textDirection: _composeUrdu
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendText(),
                    decoration: InputDecoration(
                      hintText: _composeUrdu
                          ? 'اردو یا رومن اردو میں لکھیں...'
                          : 'Message in English or Urdu...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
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
                    onPressed: _sendText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          app != null ? 'Chat • ${app.clientName}' : 'Application Chat',
        ),
      ),
      body: body,
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;

  const _ChatBubble({required this.message, required this.isMine});

  bool _looksUrdu(String text) => RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  @override
  Widget build(BuildContext context) {
    final isHandoff = message.type == MessageType.chatbotHandoff;
    final bgColor = isHandoff
        ? AppTheme.warningTint
        : isMine
        ? AppTheme.maroon
        : AppTheme.white;
    final fgColor = isHandoff
        ? AppTheme.textPrimary
        : isMine
        ? AppTheme.white
        : AppTheme.textPrimary;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: isMine
              ? null
              : Border.all(
                  color: isHandoff ? AppTheme.warning : AppTheme.maroonBorder,
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${message.senderName} (${message.senderRole})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isMine
                        ? AppTheme.white.withValues(alpha: 0.85)
                        : AppTheme.maroon,
                  ),
                ),
                if (isHandoff) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.support_agent_rounded,
                    size: 14,
                    color: AppTheme.warning,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            if (message.type == MessageType.voice)
              VoiceNotePlayer(
                durationSeconds: message.voiceDurationSec ?? 8,
                caption: message.text,
                invertedColors: isMine,
              )
            else if (message.type == MessageType.file)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isMine
                      ? AppTheme.white.withValues(alpha: 0.14)
                      : AppTheme.maroonTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.insert_drive_file_rounded,
                      color: isMine ? AppTheme.white : AppTheme.maroon,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.attachmentName ?? 'Attachment',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: fgColor,
                            ),
                          ),
                          if (message.attachmentSize != null)
                            Text(
                              message.attachmentSize!,
                              style: TextStyle(
                                fontSize: 11,
                                color: fgColor.withValues(alpha: 0.8),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                message.text,
                textDirection: _looksUrdu(message.text)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: TextStyle(fontSize: 14, height: 1.35, color: fgColor),
              ),
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('hh:mm a').format(message.sentAt),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: isMine
                        ? AppTheme.white.withValues(alpha: 0.78)
                        : AppTheme.textSecondary,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isRead
                        ? Icons.done_all_rounded
                        : Icons.done_rounded,
                    size: 14,
                    color: message.isRead
                        ? Colors.lightGreenAccent.shade100
                        : AppTheme.white.withValues(alpha: 0.75),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
