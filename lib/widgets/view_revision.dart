import 'package:flutter/widgets.dart';

/// Signals a single rebuild after a group of mutations or an in-place edit.
class ViewRevision extends ValueNotifier<int> {
  ViewRevision() : super(0);

  void refresh() => value++;

  void update(VoidCallback change) {
    change();
    refresh();
  }
}

/// Owns the notifier for a dialog or sheet, including route exit animations.
class LocalValueBuilder extends StatefulWidget {
  const LocalValueBuilder({super.key, required this.builder});

  final Widget Function(BuildContext, void Function(VoidCallback)) builder;

  @override
  State<LocalValueBuilder> createState() => _LocalValueBuilderState();
}

class _LocalValueBuilderState extends State<LocalValueBuilder> {
  final _revision = ViewRevision();

  void _update(VoidCallback change) {
    if (mounted) _revision.update(change);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _revision,
    builder: (context, _, _) => widget.builder(context, _update),
  );

  @override
  void dispose() {
    _revision.dispose();
    super.dispose();
  }
}
