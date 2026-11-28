import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../bloc/staff/staff_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/admin_extra_models.dart';
import '../../../models/admin_models.dart';
import 'form_error_box.dart';

/// Add a staff member (staff == null) or edit one. Returns the success
/// message when saved, null when cancelled.
class StaffFormDialog extends StatefulWidget {
  final AdminStaffItem? staff;

  const StaffFormDialog({super.key, this.staff});

  static Future<String?> show(BuildContext context, {AdminStaffItem? staff}) =>
      showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => BlocProvider.value(
          value: context.read<StaffCubit>(),
          child: StaffFormDialog(staff: staff),
        ),
      );

  @override
  State<StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<StaffFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.staff?.name ?? '');
  late final TextEditingController _email = TextEditingController(text: widget.staff?.email ?? '');
  final _password = TextEditingController();

  bool get _isEdit => widget.staff != null;

  final _roles = ValueNotifier<List<AdminRoleItem>?>(null);
  final _rolesError = ValueNotifier<String?>(null);
  final _rolesLoading = ValueNotifier<bool>(true);
  final _selectedRoleIds = ValueNotifier<Set<String>>(<String>{});
  final _saving = ValueNotifier<bool>(false);
  final _showPassword = ValueNotifier<bool>(false);
  final _error = ValueNotifier<String?>(null);

  late final Listenable _all = Listenable.merge(
    [_roles, _rolesError, _rolesLoading, _selectedRoleIds, _saving, _showPassword, _error],
  );

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _roles.dispose();
    _rolesError.dispose();
    _rolesLoading.dispose();
    _selectedRoleIds.dispose();
    _saving.dispose();
    _showPassword.dispose();
    _error.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    _rolesLoading.value = true;
    _rolesError.value = null;
    try {
      final roles = await context.read<StaffCubit>().getRoles();
      if (!mounted) return;
      if (_isEdit && _selectedRoleIds.value.isEmpty) {
        final names = widget.staff!.roles.map((r) => r.toUpperCase()).toSet();
        _selectedRoleIds.value =
            roles.where((r) => names.contains(r.name.toUpperCase())).map((r) => r.id).toSet();
      }
      _roles.value = roles;
    } catch (e) {
      if (!mounted) return;
      _rolesError.value = ActionResult.fromError(e, 'Could not load roles.').message;
    } finally {
      if (mounted) _rolesLoading.value = false;
    }
  }

  void _toggleRole(String id) {
    final next = Set<String>.from(_selectedRoleIds.value);
    next.contains(id) ? next.remove(id) : next.add(id);
    _selectedRoleIds.value = next;
    _error.value = null;
  }

  Future<void> _submit() async {
    if (_saving.value) return;
    _error.value = null;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoleIds.value.isEmpty) {
      _error.value = 'Pick at least one role.';
      return;
    }
    _saving.value = true;

    final cubit = context.read<StaffCubit>();
    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'email': _email.text.trim(),
      'roleIds': _selectedRoleIds.value.toList(),
      if (!_isEdit) 'password': _password.text,
    };
    final result = _isEdit
        ? await cubit.updateStaff(widget.staff!.id, data)
        : await cubit.createStaff(data);

    if (!mounted) return;
    if (result.ok) {
      Navigator.of(context).pop(result.message);
    } else {
      _saving.value = false;
      _error.value = result.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListenableBuilder(
          listenable: _all,
          builder: (context, _) {
            final saving = _saving.value;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_isEdit ? 'Edit staff member' : 'Add staff member', style: AppTextStyles.h3),
                    const SizedBox(height: 4),
                    Text(
                      _isEdit
                          ? 'Change details or roles. Roles decide what this person can do.'
                          : 'They sign in to this admin portal with this email and password.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      enabled: !saving,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.length < 2) return 'Enter at least 2 characters';
                        if (t.length > 100) return 'Keep it under 100 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      enabled: !saving,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    if (!_isEdit) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        enabled: !saving,
                        obscureText: !_showPassword.value,
                        decoration: InputDecoration(
                          labelText: 'Temporary password',
                          helperText: 'At least 8 characters. Share it securely.',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _showPassword.value ? 'Hide password' : 'Show password',
                            icon: Icon(
                              _showPassword.value
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () => _showPassword.value = !_showPassword.value,
                          ),
                        ),
                        validator: (v) => (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text('Roles', style: AppTextStyles.bodyBold),
                    const SizedBox(height: 8),
                    _buildRoles(saving),
                    if (_error.value != null) ...[
                      const SizedBox(height: 16),
                      FormErrorBox(message: _error.value!),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: saving ? null : () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: saving || _rolesLoading.value ? null : _submit,
                          child: saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.textDark,
                                  ),
                                )
                              : Text(_isEdit ? 'Save changes' : 'Add staff'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRoles(bool saving) {
    if (_rolesLoading.value) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
          ),
        ),
      );
    }
    if (_rolesError.value != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _rolesError.value!,
              style: AppTextStyles.caption.copyWith(color: AppColors.error),
            ),
          ),
          TextButton.icon(
            onPressed: _loadRoles,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Retry'),
          ),
        ],
      );
    }
    final roles = _roles.value ?? const <AdminRoleItem>[];
    if (roles.isEmpty) {
      return Text('No roles are set up on the server yet.', style: AppTextStyles.caption);
    }
    final selectedIds = _selectedRoleIds.value;
    return Column(
      children: roles.map((role) {
        final selected = selectedIds.contains(role.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: saving ? null : () => _toggleRole(role.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.lightBorder,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 20,
                    color: selected ? AppColors.primaryDark : AppColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(role.label, style: AppTextStyles.bodyBold),
                        if ((role.description ?? '').isNotEmpty)
                          Text(role.description!, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
