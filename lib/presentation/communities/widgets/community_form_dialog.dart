import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../bloc/communities/communities_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/admin_models.dart';
import '../../staff/widgets/form_error_box.dart';

/// One form for creating (community == null) and editing a community.
/// Returns the success message when saved, null when cancelled.
class CommunityFormDialog extends StatefulWidget {
  final AdminCommunityItem? community;

  const CommunityFormDialog({super.key, this.community});

  static const Map<String, String> types = {
    'OFFICE': 'Office / corporate hub',
    'COMPANY': 'Company',
    'COLLEGE': 'College / university campus',
    'APARTMENT': 'Apartment / gated township',
    'LOCAL_COMMUNITY': 'Local commute group',
  };

  static Future<String?> show(BuildContext context, {AdminCommunityItem? community}) =>
      showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => BlocProvider.value(
          value: context.read<CommunitiesCubit>(),
          child: CommunityFormDialog(community: community),
        ),
      );

  @override
  State<CommunityFormDialog> createState() => _CommunityFormDialogState();
}

class _CommunityFormDialogState extends State<CommunityFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.community?.name ?? '');
  late final _desc = TextEditingController(text: widget.community?.description ?? '');
  late final _domain = TextEditingController(text: widget.community?.domainRestriction ?? '');

  late final _type = ValueNotifier<String>(
    CommunityFormDialog.types.containsKey(widget.community?.type) ? widget.community!.type : 'OFFICE',
  );
  late final _isActive = ValueNotifier<bool>(widget.community?.isActive ?? true);
  final _saving = ValueNotifier<bool>(false);
  final _error = ValueNotifier<String?>(null);

  bool get _isEdit => widget.community != null;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _domain.dispose();
    _type.dispose();
    _isActive.dispose();
    _saving.dispose();
    _error.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving.value) return;
    _error.value = null;
    if (!_formKey.currentState!.validate()) return;
    _saving.value = true;

    final domain = _domain.text.trim();
    final desc = _desc.text.trim();
    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'type': _type.value,
      'isActive': _isActive.value,
      if (desc.isNotEmpty) 'description': desc,
      if (domain.isNotEmpty) 'domainRestriction': domain,
    };

    final cubit = context.read<CommunitiesCubit>();
    String? errorMessage;
    String successMessage = 'Community saved';
    if (_isEdit) {
      final result = await cubit.updateCommunity(widget.community!.id, data);
      if (result.ok) {
        successMessage = result.message;
      } else {
        errorMessage = result.message;
      }
    } else {
      final ok = await cubit.createCommunity(data);
      if (ok) {
        successMessage = 'Community created';
      } else {
        errorMessage = 'Could not create the community. Check the details and try again.';
      }
    }

    if (!mounted) return;
    if (errorMessage == null) {
      Navigator.of(context).pop(successMessage);
    } else {
      _saving.value = false;
      _error.value = errorMessage;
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
          listenable: Listenable.merge([_type, _isActive, _saving, _error]),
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
                    Text(_isEdit ? 'Edit community' : 'New community', style: AppTextStyles.h3),
                    const SizedBox(height: 4),
                    Text(
                      'Verified groups let colleagues, classmates or neighbours share rides safely.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      enabled: !saving,
                      decoration: const InputDecoration(labelText: 'Community name'),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.length < 3) return 'Enter at least 3 characters';
                        if (t.length > 150) return 'Keep it under 150 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _type.value,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: CommunityFormDialog.types.entries
                          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                          .toList(),
                      onChanged: saving ? null : (v) => _type.value = v ?? _type.value,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _domain,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'Email domain (optional)',
                        hintText: 'e.g. @microsoft.com',
                        helperText: 'Only people with this email domain can join.',
                      ),
                      validator: (v) => (v?.trim().length ?? 0) > 100 ? 'Keep it under 100 characters' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _desc,
                      enabled: !saving,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 1000,
                      decoration: const InputDecoration(labelText: 'Description (optional)', alignLabelWithHint: true),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isActive.value,
                      activeThumbColor: AppColors.primary,
                      title: Text('Active', style: AppTextStyles.bodyBold),
                      subtitle: Text('Inactive communities are hidden from users.', style: AppTextStyles.caption),
                      onChanged: saving ? null : (v) => _isActive.value = v,
                    ),
                    if (_error.value != null) ...[
                      const SizedBox(height: 8),
                      FormErrorBox(message: _error.value!),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: saving ? null : () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: saving ? null : _submit,
                          child: saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textDark),
                                )
                              : Text(_isEdit ? 'Save changes' : 'Create community'),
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
}
