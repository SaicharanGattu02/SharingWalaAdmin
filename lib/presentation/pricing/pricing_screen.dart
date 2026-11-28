import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/pricing/pricing_cubit.dart';
import '../../bloc/pricing/pricing_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/admin_models.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/status_badge.dart';
import '../staff/widgets/form_error_box.dart';
import 'widgets/pricing_rule_form_dialog.dart';

class PricingScreen extends StatefulWidget {
  const PricingScreen({super.key});

  @override
  State<PricingScreen> createState() => _PricingScreenState();
}

class _PricingScreenState extends State<PricingScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PricingCubit>().fetchPricingRules();
  }

  void _snack(String message, {bool ok = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: ok ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _addRule() async {
    final message = await PricingRuleFormDialog.show(context);
    if (message != null && mounted) _snack(message);
  }

  Future<void> _editRule(AdminPricingRuleItem rule) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider.value(
        value: context.read<PricingCubit>(),
        child: _EditRuleDialog(rule: rule),
      ),
    );
    if (saved == true && mounted) _snack('${_vehicleLabel(rule.vehicleType)} rule updated');
  }

  Future<void> _deleteRule(AdminPricingRuleItem rule) async {
    final confirmed = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: 'Delete pricing rule?',
        message:
            'The ${_vehicleLabel(rule.vehicleType).toLowerCase()} rule for ${rule.minimumDistanceKm.toStringAsFixed(0)}–${rule.maximumDistanceKm.toStringAsFixed(0)} km will be removed. New rides in this range will no longer use it.',
        confirmText: 'Delete',
        confirmColor: AppColors.error,
      ),
    );
    if (confirmed == null || !mounted) return;
    final result = await context.read<PricingCubit>().deletePricingRule(rule.id);
    if (mounted) _snack(result.message, ok: result.ok);
  }

  static String _vehicleLabel(String type) => type == 'BIKE' ? 'Bike' : 'Car';

  static String _money(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cost-sharing price caps', style: AppTextStyles.h3),
                      const SizedBox(height: 6),
                      Text(
                        'These limits keep rides non-commercial: drivers can only share fuel costs, never profit.',
                        style: AppTextStyles.subtitle,
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _addRule,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add rule'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: BlocBuilder<PricingCubit, PricingState>(
                builder: (context, state) {
                  if (state is PricingLoading || state is PricingInitial) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }

                  if (state is PricingError) {
                    return EmptyState(
                      title: 'Could not load pricing rules',
                      message: state.message,
                      icon: Icons.cloud_off_outlined,
                      onRetry: () => context.read<PricingCubit>().fetchPricingRules(),
                    );
                  }

                  final rules = (state as PricingLoaded).rules;
                  if (rules.isEmpty) {
                    return EmptyState(
                      title: 'No pricing rules yet',
                      message: 'Add a rule for cars and bikes so riders are never overcharged.',
                      icon: Icons.price_change_outlined,
                      onRetry: _addRule,
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => context.read<PricingCubit>().fetchPricingRules(),
                    child: GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isMobile ? 1 : 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 196,
                      ),
                      itemCount: rules.length,
                      itemBuilder: (context, i) => _ruleCard(rules[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ruleCard(AdminPricingRuleItem r) {
    final isCar = r.vehicleType == 'CAR';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isCar ? AppColors.infoBg : AppColors.purpleBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isCar ? Icons.directions_car : Icons.two_wheeler,
                    color: isCar ? AppColors.info : AppColors.purple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_vehicleLabel(r.vehicleType)} rides', style: AppTextStyles.h3.copyWith(fontSize: 16)),
                      Text(
                        '${_money(r.minimumDistanceKm)} – ${_money(r.maximumDistanceKm)} km',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: r.isActive ? 'ACTIVE' : 'INACTIVE'),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(child: _metric('Rate', '₹${_money(r.ratePerKm)}/km', AppColors.textDark)),
                Expanded(child: _metric('Max allowed', '₹${_money(r.maxContributionPerKm)}/km', AppColors.primaryDark)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _deleteRule(r),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _editRule(r),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.h2.copyWith(fontSize: 20, color: color)),
      ],
    );
  }
}

/// Edit rate, cap and active state of an existing rule. Validates the same
/// ranges as the server and shows its message if the save is rejected.
class _EditRuleDialog extends StatefulWidget {
  final AdminPricingRuleItem rule;

  const _EditRuleDialog({required this.rule});

  @override
  State<_EditRuleDialog> createState() => _EditRuleDialogState();
}

class _EditRuleDialogState extends State<_EditRuleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _rate = TextEditingController(text: _PricingScreenState._money(widget.rule.ratePerKm));
  late final _cap = TextEditingController(text: _PricingScreenState._money(widget.rule.maxContributionPerKm));
  late final ValueNotifier<bool> _active = ValueNotifier(widget.rule.isActive);
  final ValueNotifier<bool> _saving = ValueNotifier(false);
  final ValueNotifier<String?> _error = ValueNotifier(null);

  @override
  void dispose() {
    _rate.dispose();
    _cap.dispose();
    _active.dispose();
    _saving.dispose();
    _error.dispose();
    super.dispose();
  }

  String? Function(String?) _range(double min, double max) => (v) {
        final n = double.tryParse(v?.trim() ?? '');
        if (n == null) return 'Enter a number';
        if (n < min || n > max) return 'Must be ₹$min–₹$max';
        return null;
      };

  Future<void> _save() async {
    _error.value = null;
    if (!_formKey.currentState!.validate()) return;
    final rate = double.parse(_rate.text.trim());
    final cap = double.parse(_cap.text.trim());
    if (rate > cap) {
      _error.value = 'Rate per km cannot be higher than the maximum per km.';
      return;
    }
    _saving.value = true;
    final ok = await context.read<PricingCubit>().updatePricingRule(widget.rule.id, {
      'ratePerKm': rate,
      'maxContributionPerKm': cap,
      'isActive': _active.value,
    });
    if (!mounted) return;
    _saving.value = false;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      _error.value = 'Could not save the rule. Please check the values and try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rule;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: ListenableBuilder(
          listenable: Listenable.merge([_active, _saving, _error]),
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
                    Text('Edit ${_PricingScreenState._vehicleLabel(r.vehicleType).toLowerCase()} rule',
                        style: AppTextStyles.h3),
                    const SizedBox(height: 4),
                    Text(
                      '${_PricingScreenState._money(r.minimumDistanceKm)} – ${_PricingScreenState._money(r.maximumDistanceKm)} km',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 16),
                    for (final field in [
                      (_rate, 'Rate per km', _range(0.1, 50)),
                      (_cap, 'Max allowed per km', _range(0.1, 100)),
                    ]) ...[
                      TextFormField(
                        controller: field.$1,
                        enabled: !saving,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: InputDecoration(labelText: field.$2, prefixText: '₹ '),
                        validator: field.$3,
                      ),
                      const SizedBox(height: 12),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _active.value,
                      activeThumbColor: AppColors.primary,
                      title: Text('Active', style: AppTextStyles.bodyBold),
                      subtitle: Text('Only active rules are applied to new rides.', style: AppTextStyles.caption),
                      onChanged: saving ? null : (v) => _active.value = v,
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
                          onPressed: saving ? null : _save,
                          child: saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textDark),
                                )
                              : const Text('Save changes'),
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
