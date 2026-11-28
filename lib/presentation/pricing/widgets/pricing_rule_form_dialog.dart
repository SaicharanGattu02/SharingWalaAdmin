import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../bloc/pricing/pricing_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../staff/widgets/form_error_box.dart';

/// Add a cost-sharing pricing rule. Ranges match the server's validation.
/// Returns the success message when saved, null when cancelled.
class PricingRuleFormDialog extends StatefulWidget {
  const PricingRuleFormDialog({super.key});

  static Future<String?> show(BuildContext context) => showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => BlocProvider.value(
          value: context.read<PricingCubit>(),
          child: const PricingRuleFormDialog(),
        ),
      );

  @override
  State<PricingRuleFormDialog> createState() => _PricingRuleFormDialogState();
}

class _PricingRuleFormDialogState extends State<PricingRuleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _minKm = TextEditingController(text: '1');
  final _maxKm = TextEditingController(text: '500');
  final _rate = TextEditingController(text: '3.5');
  final _maxPerKm = TextEditingController(text: '5');

  final _vehicleType = ValueNotifier<String>('CAR');
  final _isActive = ValueNotifier<bool>(true);
  final _saving = ValueNotifier<bool>(false);
  final _error = ValueNotifier<String?>(null);

  @override
  void dispose() {
    for (final c in [_minKm, _maxKm, _rate, _maxPerKm]) {
      c.dispose();
    }
    _vehicleType.dispose();
    _isActive.dispose();
    _saving.dispose();
    _error.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) => double.tryParse(c.text.trim());

  String? Function(String?) _range(double min, double max, String unit) => (v) {
        final n = double.tryParse(v?.trim() ?? '');
        if (n == null) return 'Enter a number';
        if (n < min || n > max) return 'Must be $min–$max $unit';
        return null;
      };

  Future<void> _submit() async {
    if (_saving.value) return;
    _error.value = null;
    if (!_formKey.currentState!.validate()) return;

    final minKm = _num(_minKm)!;
    final maxKm = _num(_maxKm)!;
    final rate = _num(_rate)!;
    final cap = _num(_maxPerKm)!;
    if (minKm >= maxKm) {
      _error.value = 'Minimum distance must be less than maximum distance.';
      return;
    }
    if (rate > cap) {
      _error.value = 'Rate per km cannot be higher than the maximum per km.';
      return;
    }

    _saving.value = true;
    final result = await context.read<PricingCubit>().createPricingRule({
      'vehicleType': _vehicleType.value,
      'minimumDistanceKm': minKm,
      'maximumDistanceKm': maxKm,
      'ratePerKm': rate,
      'maxContributionPerKm': cap,
      'isActive': _isActive.value,
    });
    if (!mounted) return;
    if (result.ok) {
      Navigator.of(context).pop(result.message);
    } else {
      _saving.value = false;
      _error.value = result.message;
    }
  }

  Widget _numberField(
    TextEditingController c,
    String label,
    String? Function(String?) validator, {
    String? prefix,
    String? suffix,
    required bool enabled,
  }) {
    return TextFormField(
      controller: c,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      decoration: InputDecoration(labelText: label, prefixText: prefix, suffixText: suffix),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListenableBuilder(
          listenable: Listenable.merge([_vehicleType, _isActive, _saving, _error]),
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
                    Text('Add pricing rule', style: AppTextStyles.h3),
                    const SizedBox(height: 4),
                    Text(
                      'Caps keep rides cost-sharing only — riders can never be charged more than the maximum per km.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 20),
                    Text('Vehicle', style: AppTextStyles.bodyBold),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final type in const ['CAR', 'BIKE']) ...[
                          Expanded(
                            child: ChoiceChip(
                              selected: _vehicleType.value == type,
                              onSelected: saving ? null : (_) => _vehicleType.value = type,
                              selectedColor: AppColors.primary.withValues(alpha: 0.25),
                              avatar: Icon(
                                type == 'CAR' ? Icons.directions_car : Icons.two_wheeler,
                                size: 18,
                                color: AppColors.textDark,
                              ),
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(type == 'CAR' ? 'Car' : 'Bike'),
                              ),
                            ),
                          ),
                          if (type == 'CAR') const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _numberField(_minKm, 'Min distance', _range(0.5, 100, 'km'),
                              suffix: 'km', enabled: !saving),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _numberField(_maxKm, 'Max distance', _range(10, 5000, 'km'),
                              suffix: 'km', enabled: !saving),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _numberField(_rate, 'Rate per km', _range(0.1, 50, '₹'),
                              prefix: '₹ ', enabled: !saving),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _numberField(_maxPerKm, 'Max per km', _range(0.1, 100, '₹'),
                              prefix: '₹ ', enabled: !saving),
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isActive.value,
                      activeThumbColor: AppColors.primary,
                      title: Text('Active', style: AppTextStyles.bodyBold),
                      subtitle: Text('Only active rules are applied to new rides.', style: AppTextStyles.caption),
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
                              : const Text('Add rule'),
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
