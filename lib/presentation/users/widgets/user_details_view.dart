import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../bloc/users/users_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/admin_extra_models.dart';
import '../../../models/admin_models.dart';
import '../../../widgets/confirmation_dialog.dart';
import '../../../widgets/responsive_layout.dart';
import '../../../widgets/status_badge.dart';

/// Opens the full user details: a dialog on tablet/desktop, a tall
/// scrollable bottom sheet on mobile.
Future<void> showUserDetails(
  BuildContext context, {
  required AdminUserItem user,
  required UsersCubit cubit,
  required void Function(String newStatus) onStatusChange,
  required Future<void> Function(String url) onLaunch,
}) {
  final view = UserDetailsView(
    user: user,
    cubit: cubit,
    onStatusChange: onStatusChange,
    onLaunch: onLaunch,
  );

  if (ResponsiveLayout.isMobile(context)) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(heightFactor: 0.94, child: view),
    );
  }

  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: view,
      ),
    ),
  );
}

class UserDetailsView extends StatefulWidget {
  final AdminUserItem user;
  final UsersCubit cubit;
  final void Function(String newStatus) onStatusChange;
  final Future<void> Function(String url) onLaunch;

  const UserDetailsView({
    super.key,
    required this.user,
    required this.cubit,
    required this.onStatusChange,
    required this.onLaunch,
  });

  @override
  State<UserDetailsView> createState() => _UserDetailsViewState();
}

class _UserDetailsViewState extends State<UserDetailsView> {
  final ValueNotifier<bool> _loading = ValueNotifier(true);
  final ValueNotifier<String?> _error = ValueNotifier(null);
  final ValueNotifier<AdminUserDetails?> _details = ValueNotifier(null);
  final ValueNotifier<bool> _busy = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _loading.dispose();
    _error.dispose();
    _details.dispose();
    _busy.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _loading.value = true;
    _error.value = null;
    try {
      _details.value = await widget.cubit.getUserDetails(widget.user.id);
    } catch (e) {
      _error.value = ActionResult.fromError(e, 'Could not load this user\'s details.').message;
    } finally {
      if (mounted) _loading.value = false;
    }
  }

  void _snack(ActionResult r) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(r.message),
        backgroundColor: r.ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<void> _edit(AdminUserDetails d) async {
    final result = await showDialog<ActionResult>(
      context: context,
      builder: (_) => UserEditDialog(details: d, cubit: widget.cubit),
    );
    if (result == null || !mounted) return;
    _snack(result);
    if (result.ok) _load();
  }

  Future<void> _delete(AdminUserDetails d) async {
    final confirm = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: 'Delete ${d.displayName}?',
        message:
            'This permanently deletes the account. They will be signed out and lose access to their rides, bookings and chats. This cannot be undone.',
        confirmText: 'Delete user',
        confirmColor: AppColors.error,
      ),
    );
    if (confirm == null || !mounted) return;
    _busy.value = true;
    final result = await widget.cubit.deleteUser(d.id);
    if (!mounted) return;
    _busy.value = false;
    if (result.ok) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(result.message), backgroundColor: AppColors.success),
      );
    } else {
      _snack(result);
    }
  }

  void _changeStatus(String status) {
    Navigator.of(context).pop();
    widget.onStatusChange(status);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListenableBuilder(
        listenable: Listenable.merge([_loading, _error, _details, _busy]),
        builder: (context, _) {
          final d = _details.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(d),
              const Divider(height: 1, color: AppColors.lightBorder),
              Flexible(child: _body(d)),
              if (d != null) ...[
                const Divider(height: 1, color: AppColors.lightBorder),
                _actions(d),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _header(AdminUserDetails? d) {
    final name = d?.displayName ?? widget.user.displayName;
    final username = d?.username ?? widget.user.username;
    final status = d?.status ?? widget.user.status;
    final avatar = d?.avatarUrl;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 8, 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary.withValues(alpha: 0.2),
            backgroundImage: (avatar != null && avatar.startsWith('http')) ? NetworkImage(avatar) : null,
            child: (avatar != null && avatar.startsWith('http'))
                ? null
                : Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: AppTextStyles.h3.copyWith(color: AppColors.textDark),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTextStyles.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (username.isNotEmpty)
                      Flexible(
                        child: Text('@$username',
                            style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    const SizedBox(width: 8),
                    StatusBadge(status: status),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _body(AdminUserDetails? d) {
    if (_loading.value && d == null) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    if (_error.value != null && d == null) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(_error.value!, style: AppTextStyles.body, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (d == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Counts
          Row(
            children: [
              _count('Bookings', d.bookingsCount, Icons.confirmation_number_outlined),
              _count('Communities', d.communitiesCount, Icons.groups_outlined),
              _count('Reports filed', d.reportsFiledCount, Icons.flag_outlined),
              _count('Ratings', d.ratingsCount, Icons.star_outline_rounded),
            ],
          ),
          const SizedBox(height: 20),

          _section('Contact', Icons.contact_phone_outlined, [
            _row('Phone', d.phone.isEmpty ? 'Not provided' : d.phone,
                trailing: d.phone.isEmpty
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Call',
                            icon: const Icon(Icons.call_rounded, size: 18, color: AppColors.success),
                            onPressed: () => widget.onLaunch('tel:${d.phone}'),
                          ),
                          IconButton(
                            tooltip: 'WhatsApp',
                            icon: const Icon(Icons.chat_rounded, size: 18, color: AppColors.success),
                            onPressed: () =>
                                widget.onLaunch('https://wa.me/${d.phone.replaceAll(RegExp(r'[^0-9]'), '')}'),
                          ),
                        ],
                      )),
            _row('Email', d.email?.isNotEmpty == true ? d.email! : 'Not provided',
                trailing: d.email?.isNotEmpty == true
                    ? IconButton(
                        tooltip: 'Send email',
                        icon: const Icon(Icons.email_outlined, size: 18, color: AppColors.info),
                        onPressed: () => widget.onLaunch('mailto:${d.email}'),
                      )
                    : null),
          ]),

          _section('Profile', Icons.person_outline_rounded, [
            _row('Gender', _humanize(d.gender)),
            _row('Home area', _orDash(d.homeArea)),
            _row('Work area', _orDash(d.workArea)),
            _row('Joined', _formatDate(d.createdAt)),
            _row('Driver mode', d.isDriverMode ? 'On' : 'Off'),
            if (d.rating > 0) _row('Average rating', '${d.rating.toStringAsFixed(1)} ★'),
          ]),

          if (d.hasDriverProfile)
            _section('Driver', Icons.badge_outlined, [
              _row('Licence number', _orDash(d.licenseNumber)),
              _row('Verification', '', trailing: StatusBadge(status: d.driverStatus)),
              _row('Documents uploaded', '${d.documents.length}'),
              if (d.vehicles.isEmpty)
                _row('Vehicles', 'None added')
              else
                ...d.vehicles.map((v) {
                  final plate = (v['registrationNumber'] ?? v['numberPlate'] ?? v['plateNumber'])?.toString() ?? '—';
                  final model = [v['make'], v['model']].where((e) => e != null && '$e'.isNotEmpty).join(' ');
                  final type = v['vehicleType']?.toString() ?? v['type']?.toString() ?? '';
                  return _row(
                    plate,
                    model.isEmpty ? (v['color']?.toString() ?? '') : model,
                    icon: type.toUpperCase() == 'BIKE' ? Icons.two_wheeler_rounded : Icons.directions_car_rounded,
                    trailing: type.isEmpty ? null : StatusBadge(status: type),
                  );
                }),
            ]),

          _section(
            'Emergency contacts',
            Icons.health_and_safety_outlined,
            d.emergencyContacts.isEmpty
                ? [_empty('No emergency contacts added')]
                : d.emergencyContacts
                    .map((c) => _row(
                          c['name']?.toString() ?? 'Contact',
                          [c['phone'], c['relationship']].where((e) => e != null && '$e'.isNotEmpty).join(' • '),
                          icon: Icons.person_pin_rounded,
                        ))
                    .toList(),
          ),

          _section(
            'Reports against this user',
            Icons.report_gmailerrorred_outlined,
            d.reportsReceived.isEmpty
                ? [_empty('No reports — good standing')]
                : d.reportsReceived.map((r) {
                    final reporter = r['reporter'] is Map ? (r['reporter']['displayName'] ?? 'A user') : 'A user';
                    return _row(
                      _humanize(r['reason']?.toString() ?? 'Report'),
                      'by $reporter • ${_formatDate(r['createdAt']?.toString())}',
                      icon: Icons.flag_rounded,
                      trailing: StatusBadge(status: r['status']?.toString() ?? 'OPEN'),
                    );
                  }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _actions(AdminUserDetails d) {
    final busy = _busy.value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          OutlinedButton.icon(
            onPressed: busy ? null : () => _edit(d),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
          ),
          if (d.status != 'ACTIVE')
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
              onPressed: busy ? null : () => _changeStatus('ACTIVE'),
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Reactivate'),
            ),
          if (d.status != 'SUSPENDED')
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.warning),
              onPressed: busy ? null : () => _changeStatus('SUSPENDED'),
              icon: const Icon(Icons.pause_circle_outline, size: 16),
              label: const Text('Suspend'),
            ),
          if (d.status != 'BLOCKED')
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: busy ? null : () => _changeStatus('BLOCKED'),
              icon: const Icon(Icons.block, size: 16),
              label: const Text('Block'),
            ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorBg, foregroundColor: AppColors.error),
            onPressed: busy ? null : () => _delete(d),
            icon: busy
                ? const SizedBox(
                    width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error))
                : const Icon(Icons.delete_outline, size: 16),
            label: const Text('Delete user'),
          ),
        ],
      ),
    );
  }

  // --- small builders ---

  Widget _count(String label, int value, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.lightBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: AppColors.primaryDark),
            const SizedBox(height: 4),
            Text('$value', style: AppTextStyles.h3),
            Text(label,
                style: AppTextStyles.caption, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
        decoration: BoxDecoration(
          color: AppColors.lightSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: AppColors.primaryDark),
                const SizedBox(width: 6),
                Text(title, style: AppTextStyles.bodyBold),
              ],
            ),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Widget? trailing, IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                if (value.isNotEmpty) Text(value, style: AppTextStyles.bodyBold),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(text, style: AppTextStyles.caption),
      );

  static String _orDash(String? v) => (v == null || v.trim().isEmpty) ? '—' : v;

  static String _humanize(String raw) => raw
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0]}${w.substring(1).toLowerCase()}')
      .join(' ');

  static String _formatDate(String? iso) {
    final dt = iso == null ? null : DateTime.tryParse(iso);
    return dt == null ? '—' : DateFormat('d MMM yyyy').format(dt.toLocal());
  }
}

/// Edit form for a user's profile. Pops with the ActionResult on success;
/// on failure stays open and shows the server's message.
class UserEditDialog extends StatefulWidget {
  final AdminUserDetails details;
  final UsersCubit cubit;

  const UserEditDialog({super.key, required this.details, required this.cubit});

  @override
  State<UserEditDialog> createState() => _UserEditDialogState();
}

class _UserEditDialogState extends State<UserEditDialog> {
  static const _genders = ['MALE', 'FEMALE', 'OTHER', 'PREFER_NOT_TO_SAY'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.details.displayName);
  late final TextEditingController _email = TextEditingController(text: widget.details.email ?? '');
  late final TextEditingController _home = TextEditingController(text: widget.details.homeArea ?? '');
  late final TextEditingController _work = TextEditingController(text: widget.details.workArea ?? '');
  late final ValueNotifier<String> _gender = ValueNotifier(
    _genders.contains(widget.details.gender) ? widget.details.gender : 'PREFER_NOT_TO_SAY',
  );
  late final ValueNotifier<bool> _driverMode = ValueNotifier(widget.details.isDriverMode);
  final ValueNotifier<bool> _saving = ValueNotifier(false);
  final ValueNotifier<String?> _error = ValueNotifier(null);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _home.dispose();
    _work.dispose();
    _gender.dispose();
    _driverMode.dispose();
    _saving.dispose();
    _error.dispose();
    super.dispose();
  }

  Map<String, dynamic> _changes() {
    final d = widget.details;
    final out = <String, dynamic>{};
    final name = _name.text.trim();
    final email = _email.text.trim();
    final home = _home.text.trim();
    final work = _work.text.trim();
    if (name != d.displayName) out['displayName'] = name;
    if (email != (d.email ?? '')) out['email'] = email.isEmpty ? null : email;
    if (_gender.value != d.gender) out['gender'] = _gender.value;
    if (home != (d.homeArea ?? '')) out['homeArea'] = home.isEmpty ? null : home;
    if (work != (d.workArea ?? '')) out['workArea'] = work.isEmpty ? null : work;
    if (_driverMode.value != d.isDriverMode) out['isDriverMode'] = _driverMode.value;
    return out;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final changes = _changes();
    if (changes.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    _saving.value = true;
    _error.value = null;
    final result = await widget.cubit.updateUserDetails(widget.details.id, changes);
    if (!mounted) return;
    _saving.value = false;
    if (result.ok) {
      Navigator.of(context).pop(result);
    } else {
      _error.value = result.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Edit ${widget.details.displayName}', style: AppTextStyles.h3),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Display name *'),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.length < 2) return 'At least 2 characters';
                    if (t.length > 100) return 'At most 100 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email (optional)'),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return null;
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t) ? null : 'Enter a valid email';
                  },
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<String>(
                  valueListenable: _gender,
                  builder: (context, g, _) => DropdownButtonFormField<String>(
                    initialValue: g,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: _genders
                        .map((x) => DropdownMenuItem(
                              value: x,
                              child: Text(_UserDetailsViewState._humanize(x)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) _gender.value = v;
                    },
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _home,
                  maxLength: 255,
                  decoration: const InputDecoration(labelText: 'Home area', counterText: ''),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _work,
                  maxLength: 255,
                  decoration: const InputDecoration(labelText: 'Work area', counterText: ''),
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<bool>(
                  valueListenable: _driverMode,
                  builder: (context, on, _) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Driver mode', style: AppTextStyles.bodyBold),
                    subtitle: Text('User can offer rides as a host', style: AppTextStyles.caption),
                    value: on,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => _driverMode.value = v,
                  ),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: _error,
                  builder: (context, err, _) => err == null
                      ? const SizedBox.shrink()
                      : Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.errorBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(err, style: AppTextStyles.caption.copyWith(color: AppColors.error)),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ValueListenableBuilder<bool>(
          valueListenable: _saving,
          builder: (context, saving, _) => ElevatedButton(
            onPressed: saving ? null : _save,
            child: saving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save changes'),
          ),
        ),
      ],
    );
  }
}
