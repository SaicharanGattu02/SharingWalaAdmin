import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/festival/festival_cubit.dart';
import '../../bloc/festival/festival_state.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

const _presets = {
  'christmas': (
    'Christmas',
    'Merry Christmas!',
    '\u{1F385}',
    '\u{1F384}',
    '#095641',
    '#A71D37',
    '#FFD278',
  ),
  'diwali': (
    'Diwali',
    'Happy Diwali!',
    '\u{1FA94}',
    '\u{2728}',
    '#461565',
    '#932D09',
    '#FFCD62',
  ),
  'holi': (
    'Holi',
    'Happy Holi!',
    '\u{1F3A8}',
    '\u{1F308}',
    '#702AA1',
    '#A00F56',
    '#7EEBD3',
  ),
  'newYear': (
    'New Year',
    'Happy New Year!',
    '\u{1F389}',
    '\u{1F386}',
    '#162652',
    '#554593',
    '#FFE395',
  ),
  'custom': (
    'Custom',
    'Happy holidays!',
    '\u{2728}',
    '\u{2B50}',
    '#144450',
    '#523367',
    '#A8EDD9',
  ),
};

class FestivalDialog extends StatefulWidget {
  const FestivalDialog({super.key});
  @override
  State<FestivalDialog> createState() => _FestivalDialogState();
}

class _FestivalDialogState extends State<FestivalDialog> {
  final _viewRevision = ViewRevision();

  final fields = List.generate(4, (_) => TextEditingController());
  String motif = 'christmas';
  bool enabled = false;
  String? error;
  DateTime? start, end;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  void fill(List<String> values) {
    for (var i = 0; i < fields.length; i++) {
      fields[i].text = values[i];
    }
  }

  void load() => context.read<FestivalCubit>().load();

  void onState(BuildContext context, FestivalState state) {
    if (state.status == FestivalStatus.loaded) {
      final data = state.data!;
      motif = data['motif'];
      enabled = data['enabled'];
      start = DateTime.tryParse(data['startsAt'] ?? '')?.toLocal();
      end = DateTime.tryParse(data['endsAt'] ?? '')?.toLocal();
      fill([
        data['greeting'],
        data['brand'],
        data['secondary'],
        data['accent'],
      ]);
    } else if (state.status == FestivalStatus.saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Festival settings saved. Active apps refresh within five minutes.',
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  Color? swatch(int index) {
    final value = fields[index].text.trim();
    if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) return null;
    return Color(0xff000000 | int.parse(value.substring(1), radix: 16));
  }

  void save() {
    final values = fields.map((f) => f.text.trim()).toList();
    if (values.first.isEmpty || [1, 2, 3].any((i) => swatch(i) == null)) {
      _viewRevision.update(
        () => error = 'Enter a greeting and three colours in #RRGGBB format.',
      );
      return;
    }
    if (swatch(1)!.computeLuminance() > .18 ||
        swatch(2)!.computeLuminance() > .18 ||
        swatch(3)!.computeLuminance() < .4) {
      _viewRevision.update(
        () => error =
            'Choose dark brand and secondary colours and a light highlight for legibility.',
      );
      return;
    }
    if (start != null && end != null && !end!.isAfter(start!)) {
      _viewRevision.update(() => error = 'End must be after start.');
      return;
    }
    _viewRevision.update(() => error = null);
    context.read<FestivalCubit>().save({
      'enabled': enabled,
      'motif': motif,
      'greeting': values.first,
      'brand': values[1],
      'secondary': values[2],
      'accent': values[3],
      'startsAt': start?.toUtc().toIso8601String(),
      'endsAt': end?.toUtc().toIso8601String(),
    });
  }

  Future<void> choose(bool first) async {
    final current = (first ? start : end) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    _viewRevision.update(() {
      if (first) {
        start = value;
      } else {
        end = value;
      }
    });
  }

  Widget dateRow(bool first) {
    final value = first ? start : end;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(first ? 'Starts' : 'Ends'),
      subtitle: Text(
        value == null
            ? (first ? 'Immediately' : 'When disabled')
            : DateFormat('d MMM yyyy, HH:mm').format(value),
      ),
      onTap: () => choose(first),
      trailing: value == null
          ? const Icon(Icons.calendar_today_outlined)
          : IconButton(
              tooltip: 'Clear date',
              icon: const Icon(Icons.close),
              onPressed: () => _viewRevision.update(() {
                if (first) {
                  start = null;
                } else {
                  end = null;
                }
              }),
            ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) =>
      BlocConsumer<FestivalCubit, FestivalState>(
        listener: onState,
        builder: (context, state) => buildDialog(context, state),
      );

  Widget buildDialog(BuildContext context, FestivalState state) {
    final busy = state.busy;
    final loaded = state.data != null;
    final message = error ?? state.errorMessage;
    final preset = _presets[motif]!;
    final now = DateTime.now();
    final status = !enabled
        ? 'Standard app appearance'
        : end != null && !now.isBefore(end!)
        ? 'Ended'
        : start != null && now.isBefore(start!)
        ? 'Scheduled'
        : 'Active after saving';
    return AlertDialog(
      scrollable: true,
      title: const Text('Festival theme'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const LinearProgressIndicator()
            else if (!loaded)
              TextButton(onPressed: load, child: const Text('Retry'))
            else ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable in mobile app'),
                subtitle: Text(status),
                value: enabled,
                onChanged: (v) => _viewRevision.update(() => enabled = v),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: [
                      swatch(1) ?? Colors.black,
                      swatch(2) ?? Colors.black,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Text(preset.$3, style: const TextStyle(fontSize: 30)),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            fields.first.text,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(
                            Icons.directions_car_rounded,
                            color: swatch(3) ?? Colors.white,
                          ),
                        ],
                      ),
                    ),
                    Text(preset.$4, style: const TextStyle(fontSize: 30)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final e in _presets.entries)
                    ChoiceChip(
                      label: Text(e.value.$1),
                      selected: e.key == motif,
                      onSelected: (_) => _viewRevision.update(() {
                        motif = e.key;
                        final p = e.value;
                        fill([p.$2, p.$5, p.$6, p.$7]);
                        error = null;
                      }),
                    ),
                ],
              ),
              TextField(
                controller: fields[0],
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Greeting'),
                onChanged: (_) => _viewRevision.refresh(),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (int i = 1; i < 4; i++)
                    SizedBox(
                      width: 133,
                      child: TextField(
                        controller: fields[i],
                        onChanged: (_) => _viewRevision.refresh(),
                        decoration: InputDecoration(
                          labelText: ['', 'Brand', 'Secondary', 'Highlight'][i],
                          suffixIcon: Icon(Icons.circle, color: swatch(i)),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Optional schedule in local time (' + now.timeZoneName + ')',
              ),
              dateRow(true),
              dateRow(false),
            ],
            if (message != null)
              Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy || !loaded ? null : save,
          child: const Text('Save theme'),
        ),
      ],
    );
  }
}
