import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/application_model.dart';
import '../../models/document_model.dart';
import '../theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.icon,
  });

  factory StatusPill.forStage(StageStatus status) {
    return switch (status) {
      StageStatus.completed => const StatusPill(
        label: 'Completed',
        bgColor: AppTheme.successTint,
        textColor: AppTheme.success,
        icon: Icons.check_circle_rounded,
      ),
      StageStatus.inProgress => const StatusPill(
        label: 'In Progress',
        bgColor: AppTheme.maroonTint,
        textColor: AppTheme.maroon,
        icon: Icons.autorenew_rounded,
      ),
      StageStatus.pending => const StatusPill(
        label: 'Pending',
        bgColor: Color(0xFFF3EFEF),
        textColor: AppTheme.textSecondary,
        icon: Icons.schedule_rounded,
      ),
    };
  }

  factory StatusPill.forDocument(DocumentStatus status) {
    return switch (status) {
      DocumentStatus.approved => const StatusPill(
        label: 'Approved',
        bgColor: AppTheme.successTint,
        textColor: AppTheme.success,
        icon: Icons.verified_rounded,
      ),
      DocumentStatus.needsCorrection => const StatusPill(
        label: 'Needs Correction',
        bgColor: AppTheme.dangerTint,
        textColor: AppTheme.danger,
        icon: Icons.warning_amber_rounded,
      ),
      DocumentStatus.aiPreScreened => const StatusPill(
        label: 'AI Pre-Screened',
        bgColor: AppTheme.warningTint,
        textColor: AppTheme.warning,
        icon: Icons.auto_awesome_rounded,
      ),
      DocumentStatus.uploaded => const StatusPill(
        label: 'Uploaded',
        bgColor: AppTheme.infoTint,
        textColor: AppTheme.info,
        icon: Icons.cloud_done_rounded,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Interactive voice note playback bar for chat messages & document voice comments.
class VoiceNotePlayer extends StatefulWidget {
  final int durationSeconds;
  final String? caption;
  final bool invertedColors;

  const VoiceNotePlayer({
    super.key,
    required this.durationSeconds,
    this.caption,
    this.invertedColors = false,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  bool _isPlaying = false;
  int _elapsed = 0;
  Timer? _timer;

  void _togglePlay() {
    if (_isPlaying) {
      _timer?.cancel();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() {
      _isPlaying = true;
      if (_elapsed >= widget.durationSeconds) _elapsed = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_elapsed + 1 >= widget.durationSeconds) {
        t.cancel();
        setState(() {
          _isPlaying = false;
          _elapsed = 0;
        });
      } else {
        setState(() => _elapsed++);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.invertedColors ? AppTheme.white : AppTheme.maroon;
    final muted = widget.invertedColors
        ? AppTheme.white.withValues(alpha: 0.8)
        : AppTheme.textSecondary;
    final progress = widget.durationSeconds > 0
        ? _elapsed / widget.durationSeconds
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: _togglePlay,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: fg,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _isPlaying ? progress : 0.35,
                      minHeight: 5,
                      backgroundColor: fg.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(fg),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isPlaying
                        ? 'Playing ${_elapsed}s / ${widget.durationSeconds}s'
                        : 'Voice Note • 0:${widget.durationSeconds.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 11,
                      color: muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (widget.caption != null && widget.caption!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            widget.caption!,
            style: TextStyle(
              fontSize: 12.5,
              color: widget.invertedColors
                  ? AppTheme.white
                  : AppTheme.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Visual 7-Stage Workflow Timeline (File Checking -> Completion).
class WorkflowStagesTimeline extends StatelessWidget {
  final List<ApplicationStageState> stages;
  final bool isUrdu;
  final void Function(ApplicationStageState stage)? onStageTap;

  const WorkflowStagesTimeline({
    super.key,
    required this.stages,
    this.isUrdu = false,
    this.onStageTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(stages.length, (i) {
        final s = stages[i];
        final isLast = i == stages.length - 1;
        final dotColor = switch (s.status) {
          StageStatus.completed => AppTheme.success,
          StageStatus.inProgress => AppTheme.maroon,
          StageStatus.pending => AppTheme.maroonBorder,
        };

        return InkWell(
          onTap: onStageTap != null ? () => onStageTap!(s) : null,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: s.status == StageStatus.pending
                            ? AppTheme.white
                            : dotColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: dotColor, width: 2),
                      ),
                      child: Center(
                        child: s.status == StageStatus.completed
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: AppTheme.white,
                              )
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: s.status == StageStatus.inProgress
                                      ? AppTheme.white
                                      : AppTheme.textSecondary,
                                ),
                              ),
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 40,
                        color: s.status == StageStatus.completed
                            ? AppTheme.success.withValues(alpha: 0.45)
                            : AppTheme.maroonBorder,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: s.status == StageStatus.inProgress
                          ? AppTheme.maroonTint.withValues(alpha: 0.6)
                          : AppTheme.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: s.status == StageStatus.inProgress
                            ? AppTheme.maroon
                            : AppTheme.maroonBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isUrdu ? s.urduTitle : s.title,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            StatusPill.forStage(s.status),
                          ],
                        ),
                        if (s.notes.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            s.notes,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                        if (onStageTap != null) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Tap to update stage',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.maroon,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
