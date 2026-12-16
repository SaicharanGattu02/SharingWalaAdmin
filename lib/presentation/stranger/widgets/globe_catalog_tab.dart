import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/api_config/admin_endpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/api_client.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class GlobeCatalogTab extends StatefulWidget {
  const GlobeCatalogTab({super.key, this.searchQuery = ''});

  final String searchQuery;

  @override
  State<GlobeCatalogTab> createState() => _GlobeCatalogTabState();
}

class _GlobeCatalogTabState extends State<GlobeCatalogTab> {
  final ValueNotifier<bool> _loading = ValueNotifier(false);
  final ValueNotifier<String?> _error = ValueNotifier(null);
  final ValueNotifier<List<Map<String, dynamic>>> _destinations = ValueNotifier(
    const [],
  );
  final ValueNotifier<Map<String, dynamic>> _pricingConfig = ValueNotifier(
    const {},
  );

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _loading.dispose();
    _error.dispose();
    _destinations.dispose();
    _pricingConfig.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    _loading.value = true;
    _error.value = null;
    try {
      final resp = await ApiClient.dio.get(AdminEndpoints.globeAdminDestinations);
      final root = resp.data;
      final data = (root is Map && root['data'] is Map)
          ? root['data'] as Map
          : (root is Map ? root : null);
      if (data != null) {
        final rawDests = data['destinations'];
        final rawPricing = data['pricingConfig'];
        if (rawDests is List) {
          _destinations.value = rawDests
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (rawPricing is Map) {
          _pricingConfig.value = Map<String, dynamic>.from(rawPricing);
        }
      }
    } catch (e) {
      _error.value = 'Failed to load globe catalog: $e';
    } finally {
      if (mounted) _loading.value = false;
    }
  }

  Future<void> _exportJson() async {
    try {
      final payload = {
        'pricingConfig': _pricingConfig.value,
        'destinations': _destinations.value,
      };
      final pretty = const JsonEncoder.withIndent('  ').convert(payload);
      await Clipboard.setData(ClipboardData(text: pretty));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Full Globe JSON copied to clipboard (ready to edit & re-import)'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _showImportDialog() async {
    final ctrl = TextEditingController();
    String mode = 'merge';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => LocalValueBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Dump / Import Globe JSON'),
          content: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paste exported or updated JSON ({ "pricingConfig": {...}, "destinations": [...] }) to update prices, itineraries & destinations in bulk:',
                  style: TextStyle(fontSize: 12.5, color: Colors.blueGrey),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Import mode: ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Merge (Update & Add)'),
                      selected: mode == 'merge',
                      onSelected: (_) => setDlg(() => mode = 'merge'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Replace All'),
                      selected: mode == 'replace',
                      onSelected: (_) => setDlg(() => mode = 'replace'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  maxLines: 12,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: InputDecoration(
                    hintText: '{ "pricingConfig": {...}, "destinations": [...] }',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Import & Apply'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || ctrl.text.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(ctrl.text.trim());
      final body = decoded is List
          ? {'destinations': decoded, 'mode': mode}
          : decoded is Map<String, dynamic>
              ? {...decoded, 'mode': mode}
              : throw const FormatException('Root must be JSON object or array');

      await ApiClient.dio.post(
        AdminEndpoints.globeAdminImport,
        queryParameters: {'mode': mode},
        data: body,
      );
      await _loadConfig();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Globe catalog imported & applied live!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _showPricingDialog() async {
    final cfg = _pricingConfig.value;
    final ctrls = {
      'busShortBase': TextEditingController(text: '${cfg['busShortBase'] ?? 600}'),
      'busShortPerKm': TextEditingController(text: '${cfg['busShortPerKm'] ?? 1.1}'),
      'busLongBase': TextEditingController(text: '${cfg['busLongBase'] ?? 900}'),
      'busLongPerKm': TextEditingController(text: '${cfg['busLongPerKm'] ?? 0.95}'),
      'trainMultiplier': TextEditingController(text: '${cfg['trainMultiplier'] ?? 1.14}'),
      'roadBase': TextEditingController(text: '${cfg['roadBase'] ?? 950}'),
      'roadPerKm': TextEditingController(text: '${cfg['roadPerKm'] ?? 4.8}'),
      'flightBase': TextEditingController(text: '${cfg['flightBase'] ?? 4200}'),
      'flightPerKm': TextEditingController(text: '${cfg['flightPerKm'] ?? 2.6}'),
      'bufferRatio': TextEditingController(text: '${cfg['bufferRatio'] ?? 0.05}'),
      'peakMultiplier': TextEditingController(text: '${cfg['peakMultiplier'] ?? 1.0}'),
    };

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Global Transport & Pricing Config'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in ctrls.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: entry.value,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: entry.key,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Rates')),
        ],
      ),
    );

    if (ok != true) return;
    try {
      final payload = <String, dynamic>{};
      for (final e in ctrls.entries) {
        final v = double.tryParse(e.value.text.trim());
        if (v != null) payload[e.key] = v;
      }
      await ApiClient.dio.put(AdminEndpoints.globeAdminPricingConfig, data: payload);
      await _loadConfig();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pricing config updated'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _showDestinationDialog({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final placeCtrl = TextEditingController(text: existing?['place']?.toString() ?? '');
    final emojiCtrl = TextEditingController(text: existing?['emoji']?.toString() ?? '📍');
    final vibeCtrl = TextEditingController(text: existing?['vibe']?.toString() ?? 'Explore');
    final daysCtrl = TextEditingController(text: '${existing?['days'] ?? 3}');
    final stayCtrl = TextEditingController(text: '${existing?['stayPerNight'] ?? 1000}');
    final foodCtrl = TextEditingController(text: '${existing?['foodPerDay'] ?? 550}');
    final localCtrl = TextEditingController(text: '${existing?['localPerDay'] ?? 220}');
    final actCtrl = TextEditingController(text: '${existing?['actPerDay'] ?? 450}');
    final latCtrl = TextEditingController(text: '${existing?['lat'] ?? 22.8}');
    final lonCtrl = TextEditingController(text: '${existing?['lon'] ?? 79.0}');
    final seasonCtrl = TextEditingController(text: existing?['seasonNote']?.toString() ?? 'Pleasant weather');
    final taglineCtrl = TextEditingController(text: existing?['tagline']?.toString() ?? '');
    final hlCtrl = TextEditingController(
      text: (existing?['highlights'] is List) ? (existing!['highlights'] as List).join('\n') : '',
    );
    final eatCtrl = TextEditingController(
      text: (existing?['mustEat'] is List) ? (existing!['mustEat'] as List).join(', ') : '',
    );
    final tipsCtrl = TextEditingController(
      text: (existing?['proTips'] is List) ? (existing!['proTips'] as List).join('\n') : '',
    );
    final avoidCtrl = TextEditingController(
      text: (existing?['avoidThis'] is List) ? (existing!['avoidThis'] as List).join('\n') : '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit ${existing['name']}' : 'Add Globe Destination'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: _field(nameCtrl, 'City Name')),
                    const SizedBox(width: 8),
                    Expanded(child: _field(placeCtrl, 'State / UT')),
                    const SizedBox(width: 8),
                    SizedBox(width: 72, child: _field(emojiCtrl, 'Emoji')),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _field(vibeCtrl, 'Vibe')),
                    const SizedBox(width: 8),
                    Expanded(child: _field(daysCtrl, 'Days', numeric: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(seasonCtrl, 'Season Note')),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: _field(stayCtrl, 'Stay / night (₹)', numeric: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(foodCtrl, 'Food / day (₹)', numeric: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(localCtrl, 'Local / day (₹)', numeric: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(actCtrl, 'Act / day (₹)', numeric: true)),
                  ],
                ),
                if (!isEdit)
                  Row(
                    children: [
                      Expanded(child: _field(latCtrl, 'Latitude', numeric: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _field(lonCtrl, 'Longitude', numeric: true)),
                    ],
                  ),
                _field(taglineCtrl, 'Tagline'),
                _field(hlCtrl, 'Highlights (one per line, used for day-wise plan)', lines: 4),
                _field(eatCtrl, 'Must Eat (comma-separated)'),
                _field(tipsCtrl, 'Pro Tips (one per line)', lines: 3),
                _field(avoidCtrl, 'Avoid This (one per line)', lines: 2),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (ok != true) return;
    try {
      final payload = {
        'name': nameCtrl.text.trim(),
        'place': placeCtrl.text.trim(),
        'emoji': emojiCtrl.text.trim(),
        'vibe': vibeCtrl.text.trim(),
        'days': int.tryParse(daysCtrl.text.trim()) ?? 3,
        'stayPerNight': int.tryParse(stayCtrl.text.trim()) ?? 1000,
        'foodPerDay': int.tryParse(foodCtrl.text.trim()) ?? 550,
        'localPerDay': int.tryParse(localCtrl.text.trim()) ?? 220,
        'actPerDay': int.tryParse(actCtrl.text.trim()) ?? 450,
        'lat': double.tryParse(latCtrl.text.trim()) ?? 22.8,
        'lon': double.tryParse(lonCtrl.text.trim()) ?? 79.0,
        'seasonNote': seasonCtrl.text.trim(),
        'tagline': taglineCtrl.text.trim(),
        'highlights': hlCtrl.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        'mustEat': eatCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        'proTips': tipsCtrl.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        'avoidThis': avoidCtrl.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      };
      if (isEdit) {
        await ApiClient.dio.put(
          AdminEndpoints.globeAdminDestinationById(existing['id'].toString()),
          data: payload,
        );
      } else {
        await ApiClient.dio.post(AdminEndpoints.globeAdminDestinations, data: payload);
      }
      await _loadConfig();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'Destination updated' : 'Destination added'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${e.message}'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Widget _field(TextEditingController c, String label, {bool numeric = false, int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        maxLines: lines,
        keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  Future<void> _toggleActive(Map<String, dynamic> item, bool active) async {
    try {
      await ApiClient.dio.put(
        AdminEndpoints.globeAdminDestinationById(item['id'].toString()),
        data: {'isActive': active},
      );
      await _loadConfig();
    } catch (_) {}
  }

  Future<void> _deleteDestination(Map<String, dynamic> item) async {
    try {
      await ApiClient.dio.delete(
        AdminEndpoints.globeAdminDestinationById(item['id'].toString()),
      );
      await _loadConfig();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () => _showDestinationDialog(),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('Add Destination'),
            ),
            OutlinedButton.icon(
              onPressed: _showPricingDialog,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Global Transport & Rates'),
            ),
            OutlinedButton.icon(
              onPressed: _showImportDialog,
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Import / Dump JSON'),
            ),
            OutlinedButton.icon(
              onPressed: _exportJson,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Export JSON'),
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: _loadConfig,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ValueListenableBuilder<bool>(
            valueListenable: _loading,
            builder: (context, loading, _) {
              if (loading && _destinations.value.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              return ValueListenableBuilder<String?>(
                valueListenable: _error,
                builder: (context, err, _) {
                  if (err != null && _destinations.value.isEmpty) {
                    return Center(child: Text(err, style: const TextStyle(color: AppColors.error)));
                  }
                  return ValueListenableBuilder<List<Map<String, dynamic>>>(
                    valueListenable: _destinations,
                    builder: (context, items, _) {
                      final q = widget.searchQuery.trim().toLowerCase();
                      final filtered = q.isEmpty
                          ? items
                          : items
                                .where((d) =>
                                    '${d['name']} ${d['place']} ${d['vibe']}'
                                        .toLowerCase()
                                        .contains(q))
                                .toList();
                      return ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final d = filtered[i];
                          final isActive = d['isActive'] != false;
                          return Card(
                            child: ListTile(
                              leading: Text(
                                d['emoji']?.toString() ?? '📍',
                                style: const TextStyle(fontSize: 24),
                              ),
                              title: Text(
                                '${d['name']} (${d['place']}) · ${d['days']}d · ${d['vibe']}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                'Stay ₹${d['stayPerNight']}/nt · Food ₹${d['foodPerDay']}/d · Local ₹${d['localPerDay']}/d · Act ₹${d['actPerDay']}/d',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: isActive,
                                    onChanged: (v) => _toggleActive(d, v),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit destination',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _showDestinationDialog(existing: d),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete destination',
                                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                    onPressed: () => _deleteDestination(d),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
