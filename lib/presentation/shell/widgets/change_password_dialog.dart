import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../bloc/auth/admin_auth_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Change the signed-in admin's password. Shows the server's message when
/// the change is rejected (e.g. wrong current password).
class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  static Future<void> show(BuildContext context) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => const ChangePasswordDialog(),
    );
    if (changed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated. Use your new password next time you sign in.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final ValueNotifier<bool> _saving = ValueNotifier(false);
  final ValueNotifier<String?> _serverError = ValueNotifier(null);
  final ValueNotifier<Set<int>> _visible = ValueNotifier(<int>{});

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    _saving.dispose();
    _serverError.dispose();
    _visible.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    _serverError.value = null;
    if (!_formKey.currentState!.validate()) return;
    _saving.value = true;
    final result = await context.read<AdminAuthCubit>().changePassword(_current.text, _new.text);
    if (!mounted) return;
    _saving.value = false;
    if (result.ok) {
      Navigator.of(context).pop(true);
    } else {
      _serverError.value = result.message;
    }
  }

  Widget _field({
    required int index,
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    TextInputAction action = TextInputAction.next,
  }) {
    return ValueListenableBuilder<Set<int>>(
      valueListenable: _visible,
      builder: (context, visible, _) {
        final shown = visible.contains(index);
        return TextFormField(
          controller: controller,
          obscureText: !shown,
          textInputAction: action,
          onFieldSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: IconButton(
              tooltip: shown ? 'Hide' : 'Show',
              icon: Icon(shown ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
              onPressed: () {
                final next = Set<int>.from(visible);
                shown ? next.remove(index) : next.add(index);
                _visible.value = next;
              },
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.key_rounded, color: AppColors.primaryDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Change password', style: AppTextStyles.h3)),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Use at least 8 characters. You stay signed in on this device.',
                    style: AppTextStyles.caption),
                const SizedBox(height: 20),
                _field(
                  index: 0,
                  controller: _current,
                  label: 'Current password',
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your current password' : null,
                ),
                const SizedBox(height: 14),
                _field(
                  index: 1,
                  controller: _new,
                  label: 'New password',
                  validator: (v) {
                    if (v == null || v.length < 8) return 'Use at least 8 characters';
                    if (v == _current.text) return 'New password must be different from the current one';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  index: 2,
                  controller: _confirm,
                  label: 'Confirm new password',
                  action: TextInputAction.done,
                  validator: (v) => v != _new.text ? 'Passwords do not match' : null,
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: _serverError,
                  builder: (context, error, _) {
                    if (error == null) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(error,
                                style: AppTextStyles.caption.copyWith(color: AppColors.error)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                ValueListenableBuilder<bool>(
                  valueListenable: _saving,
                  builder: (context, saving, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: saving ? null : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: saving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textDark,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textDark),
                              )
                            : const Text('Update password', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
