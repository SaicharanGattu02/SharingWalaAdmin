import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../core/api_config/admin_endpoints.dart';
import '../../services/api_client.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

class MarkerDialog extends StatefulWidget {
  const MarkerDialog({super.key});
  @override
  State<MarkerDialog> createState() => _MarkerDialogState();
}

class _MarkerDialogState extends State<MarkerDialog> {
  final _viewRevision = ViewRevision();

  String kind = 'car';
  Uint8List? preview;
  bool busy = false;
  bool loaded = false;
  bool changed = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> run(Future<void> Function() action) async {
    _viewRevision.update(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not complete this action. Please try again.';
    } finally {
      if (mounted) _viewRevision.update(() => busy = false);
    }
  }

  Future<void> load() => run(() async {
    loaded = false;
    preview = null;
    final url = AdminEndpoints.baseUrl.replaceFirst(
      RegExp(r'/admin$'),
      '/public/vehicle-marker',
    );
    final response = await Dio()
        .get(url, queryParameters: {'kind': kind})
        .timeout(const Duration(seconds: 10));
    final png = response.data['data']['png'] as String?;
    preview = png == null ? null : base64Decode(png);
    loaded = true;
  });

  Future<void> pick() => run(() async {
    const type = XTypeGroup(
      label: 'PNG',
      extensions: ['png'],
      uniformTypeIdentifiers: ['public.png'],
      mimeTypes: ['image/png'],
    );
    final file = await openFile(acceptedTypeGroups: [type]);
    if (file == null) return;
    if (await file.length() > 262144) {
      throw const FormatException('Choose a PNG under 256 KB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length < 24 ||
        ByteData.sublistView(bytes).getUint32(0) != 0x89504e47) {
      throw const FormatException('Choose a PNG file.');
    }
    final header = ByteData.sublistView(bytes);
    final size = header.getUint32(16);
    if (size < 64 || size > 512 || size != header.getUint32(20)) {
      throw const FormatException(
        'Choose a square image 64 to 512 pixels wide.',
      );
    }
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      (await codec.getNextFrame()).image.dispose();
    } finally {
      codec.dispose();
    }
    preview = bytes;
    changed = true;
  });

  Future<void> save() => run(() async {
    await ApiClient.dio.put(
      '/vehicle-marker',
      data: {
        'kind': kind,
        'png': preview == null ? null : base64Encode(preview!),
      },
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Icon saved. Reopen the live trip map to see it.'),
      ),
    );
    Navigator.pop(context);
  });

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Live trip icons'),
    content: SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'car',
                label: Text('Car'),
                icon: Icon(Icons.directions_car),
              ),
              ButtonSegment(
                value: 'bike',
                label: Text('Bike'),
                icon: Icon(Icons.two_wheeler),
              ),
            ],
            selected: {kind},
            onSelectionChanged: busy || changed
                ? null
                : (values) {
                    kind = values.first;
                    load();
                  },
          ),
          const SizedBox(height: 16),
          const Text(
            'Use a top view facing up, centred on a transparent square PNG. 64-512 px, up to 256 KB.',
          ),
          const SizedBox(height: 12),
          Container(
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xffe5eff0),
              borderRadius: BorderRadius.circular(16),
            ),
            child: busy
                ? const CircularProgressIndicator()
                : !loaded
                ? TextButton(onPressed: load, child: const Text('Retry'))
                : preview == null
                ? Text('Built-in $kind icon')
                : Image.memory(preview!, width: 64, height: 64),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          Wrap(
            children: [
              TextButton.icon(
                onPressed: busy || !loaded ? null : pick,
                icon: const Icon(Icons.upload),
                label: const Text('Choose PNG'),
              ),
              TextButton(
                onPressed: busy || preview == null
                    ? null
                    : () => _viewRevision.update(() {
                        preview = null;
                        changed = true;
                      }),
                child: const Text('Use default'),
              ),
            ],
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
        onPressed: !changed || busy ? null : save,
        child: const Text('Save icon'),
      ),
    ],
  );

  @override
  void dispose() {
    _viewRevision.dispose();
    super.dispose();
  }
}
