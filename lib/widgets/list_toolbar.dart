import 'dart:async';

import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'package:sharingwalaadmin/widgets/view_revision.dart';

/// Search box that searches as you type (after a short pause), on Enter, and
/// clears with one tap. Keeps its own controller so callers only get the
/// final, trimmed query.
class SearchField extends StatefulWidget {
  final String initialValue;
  final String hintText;
  final ValueChanged<String> onSearch;
  final Duration debounce;

  const SearchField({
    super.key,
    required this.onSearch,
    this.initialValue = '',
    this.hintText = 'Search',
    this.debounce = const Duration(milliseconds: 450),
  });

  @override
  State<SearchField> createState() => SearchFieldState();
}

class SearchFieldState extends State<SearchField> {
  final _viewRevision = ViewRevision();

  late final TextEditingController _controller = TextEditingController(text: widget.initialValue);
  Timer? _timer;
  String _lastSent = '';

  @override
  void initState() {
    super.initState();
    _lastSent = widget.initialValue.trim();
  }

  @override
  void dispose() {
    _viewRevision.dispose();
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Clears the box (without triggering a search); used by "Clear filters".
  void clear() {
    _timer?.cancel();
    _controller.clear();
    _lastSent = '';
    _viewRevision.refresh();
  }

  void _send() {
    _timer?.cancel();
    final q = _controller.text.trim();
    if (q == _lastSent) return; // nothing new to search for
    _lastSent = q;
    widget.onSearch(q);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _viewRevision,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onChanged: (_) {
        _viewRevision.refresh(); // show / hide the clear button
        _timer?.cancel();
        _timer = Timer(widget.debounce, _send);
      },
      onSubmitted: (_) => _send(),
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  _controller.clear();
                  _viewRevision.refresh();
                  _send();
                },
              ),
      ),
    );
  }
}

/// Compact filter pill: shows "Label: Value", highlights when it is not on
/// its default ("all") value, and opens a menu of options.
class FilterSelect<T> extends StatelessWidget {
  final String label;
  final T value;
  final T defaultValue;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final IconData? icon;

  const FilterSelect({
    super.key,
    required this.label,
    required this.value,
    required this.defaultValue,
    required this.options,
    required this.onChanged,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final active = value != defaultValue;
    final text = active ? '$label: ${options[value] ?? value}' : label;

    return PopupMenuButton<T>(
      tooltip: 'Filter by ${label.toLowerCase()}',
      initialValue: value,
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (_) => options.entries
          .map((e) => PopupMenuItem<T>(
                value: e.key,
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: e.key == value ? const Icon(Icons.check_rounded, size: 18, color: AppColors.primary) : null,
                    ),
                    const SizedBox(width: 6),
                    Text(e.value),
                  ],
                ),
              ))
          .toList(),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? AppColors.primaryLight : AppColors.lightBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: active ? AppColors.primary : AppColors.textMuted),
              const SizedBox(width: 6),
            ],
            Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? AppColors.primaryDark : AppColors.textDark,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 18, color: active ? AppColors.primary : AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Header card for list screens: title + live count on the left, search and
/// actions on the right, filter pills underneath with "Clear filters".
class ListToolbar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? search;
  final List<Widget> filters;
  final List<Widget> actions;
  final bool showClear;
  final VoidCallback? onClear;

  const ListToolbar({
    super.key,
    required this.title,
    this.subtitle,
    this.search,
    this.filters = const [],
    this.actions = const [],
    this.showClear = false,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, c) {
            final narrow = c.maxWidth < 720;
            final heading = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.h3),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppTextStyles.caption),
                ],
              ],
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (narrow) ...[
                  Row(children: [Expanded(child: heading), ...actions]),
                  if (search != null) ...[const SizedBox(height: 12), search!],
                ] else
                  Row(
                    children: [
                      Expanded(child: heading),
                      if (search != null) ...[SizedBox(width: 320, child: search!), const SizedBox(width: 10)],
                      ...actions,
                    ],
                  ),
                if (filters.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ...filters,
                      if (showClear && onClear != null)
                        TextButton.icon(
                          onPressed: onClear,
                          icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                          label: const Text('Clear filters'),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Refresh button that shows a spinner while [busy].
class RefreshAction extends StatelessWidget {
  final bool busy;
  final VoidCallback onPressed;

  const RefreshAction({super.key, required this.busy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Refresh',
      onPressed: busy ? null : onPressed,
      style: IconButton.styleFrom(
        side: const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        fixedSize: const Size(40, 40),
      ),
      icon: busy
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.refresh_rounded, size: 20, color: AppColors.textDark),
    );
  }
}
