import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

/// Standard "are you sure?" dialog. Returns `{'confirmed': true, 'reason': ..}`
/// when confirmed, or null when cancelled.
///
/// When [requireReason] is set, the confirm button stays disabled until a
/// reason is typed (and says so), instead of silently ignoring the tap.
class ConfirmationDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmText;
  final Color confirmColor;
  final bool requireReason;
  final String? reasonHint;

  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = 'Confirm',
    this.confirmColor = AppColors.primary,
    this.requireReason = false,
    this.reasonHint,
  });

  @override
  State<ConfirmationDialog> createState() => _ConfirmationDialogState();
}

class _ConfirmationDialogState extends State<ConfirmationDialog> {
  final _viewRevision = ViewRevision();

  final _reasonController = TextEditingController();

  bool get _isDanger => widget.confirmColor == AppColors.error;
  bool get _canConfirm => !widget.requireReason || _reasonController.text.trim().isNotEmpty;

  @override
  void dispose() {
    _viewRevision.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_canConfirm) return;
    Navigator.of(context).pop({'confirmed': true, 'reason': _reasonController.text.trim()});
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final accent = widget.confirmColor;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isDanger ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: AppTextStyles.h3),
                        const SizedBox(height: 8),
                        Text(widget.message, style: AppTextStyles.body.copyWith(color: AppColors.textMuted, height: 1.45)),
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.requireReason) ...[
                const SizedBox(height: 18),
                Text('Reason', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 6),
                TextField(
                  controller: _reasonController,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: (_) => _viewRevision.refresh(),
                  decoration: InputDecoration(
                    hintText: widget.reasonHint ?? 'Explain why...',
                    helperText: _canConfirm ? null : 'A reason is required. It is recorded in the audit log.',
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _canConfirm ? _confirm : null,
                    child: Text(widget.confirmText),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
