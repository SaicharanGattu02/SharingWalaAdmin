import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/admin_page.dart';

/// Footer for server-paginated tables: "Showing 21–40 of 132", a rows-per-page
/// picker and page buttons (first / prev / numbered pages / next / last).
///
/// On narrow screens it collapses to "Page 2 of 7" with prev / next.
class PaginationBar extends StatelessWidget {
  final int page;
  final int totalPages;
  final int total;
  final int limit;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int>? onLimitChanged;
  final List<int> limitOptions;

  /// Disables the buttons while a page is loading.
  final bool busy;

  /// What is being counted, e.g. "rides".
  final String itemLabel;

  const PaginationBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.total,
    required this.limit,
    required this.onPageChanged,
    this.onLimitChanged,
    this.limitOptions = const [10, 20, 50, 100],
    this.busy = false,
    this.itemLabel = 'results',
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) => _build(context, c.maxWidth));

  Widget _build(BuildContext context, double width) {
    final pages = totalPages < 1 ? 1 : totalPages;
    final from = total == 0 ? 0 : ((page - 1) * limit) + 1;
    final to = (page * limit) > total ? total : page * limit;
    // Decided by the space this bar really has (the sidebar takes part of the screen).
    final narrow = width < 640;
    final showLimit = onLimitChanged != null && width >= 860;

    final summary = Text(
      total == 0 ? 'No $itemLabel' : 'Showing $from–$to of $total $itemLabel',
      style: const TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w500),
    );

    final canPrev = !busy && page > 1;
    final canNext = !busy && page < pages;

    if (narrow) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            Expanded(child: summary),
            _NavButton(icon: Icons.chevron_left, tooltip: 'Previous page', onTap: canPrev ? () => onPageChanged(page - 1) : null),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('$page / $pages', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
            _NavButton(icon: Icons.chevron_right, tooltip: 'Next page', onTap: canNext ? () => onPageChanged(page + 1) : null),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          summary,
          if (showLimit) ...[
            const SizedBox(width: 20),
            const Text('Rows per page', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
            const SizedBox(width: 8),
            Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.lightBorder),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: limitOptions.contains(limit) ? limit : null,
                  hint: Text('$limit'),
                  isDense: true,
                  style: const TextStyle(fontSize: 13, color: AppColors.textDark, fontWeight: FontWeight.w600),
                  items: limitOptions.map((v) => DropdownMenuItem(value: v, child: Text('$v'))).toList(),
                  onChanged: busy ? null : (v) => v != null ? onLimitChanged!(v) : null,
                ),
              ),
            ),
          ],
          const Spacer(),
          _NavButton(icon: Icons.first_page, tooltip: 'First page', onTap: canPrev ? () => onPageChanged(1) : null),
          _NavButton(icon: Icons.chevron_left, tooltip: 'Previous page', onTap: canPrev ? () => onPageChanged(page - 1) : null),
          const SizedBox(width: 4),
          ..._pageItems(pages).map((p) {
            if (p == null) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('…', style: TextStyle(color: AppColors.textMuted)),
              );
            }
            final selected = p == page;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: (busy || selected) ? null : () => onPageChanged(p),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 34),
                    height: 34,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.lightBorder),
                    ),
                    child: Text(
                      '$p',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(width: 4),
          _NavButton(icon: Icons.chevron_right, tooltip: 'Next page', onTap: canNext ? () => onPageChanged(page + 1) : null),
          _NavButton(icon: Icons.last_page, tooltip: 'Last page', onTap: canNext ? () => onPageChanged(pages) : null),
        ],
      ),
    );
  }

  /// Page numbers to show (at most 7 slots); null means a "…" gap. The first
  /// and last pages are always shown, plus the pages around the current one.
  List<int?> _pageItems(int pages) {
    if (pages <= 7) return List.generate(pages, (i) => i + 1);
    if (page <= 4) return [1, 2, 3, 4, 5, null, pages];
    if (page >= pages - 3) return [1, null, pages - 4, pages - 3, pages - 2, pages - 1, pages];
    return [1, null, page - 1, page, page + 1, null, pages];
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _NavButton({required this.icon, required this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      color: AppColors.textDark,
      disabledColor: AppColors.lightBorder,
      onPressed: onTap,
    );
  }
}

/// Everything that goes under a paginated list: an error strip when the
/// last page change failed (with Retry), a thin progress line while the next
/// page loads, and the [PaginationBar]. Hidden when the list is empty.
class PagedFooter extends StatelessWidget {
  final PageInfo info;
  final bool refreshing;
  final String? error;
  final String itemLabel;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int>? onLimitChanged;
  final VoidCallback onRetry;

  const PagedFooter({
    super.key,
    required this.info,
    required this.refreshing,
    required this.onPageChanged,
    required this.onRetry,
    this.onLimitChanged,
    this.error,
    this.itemLabel = 'results',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 2,
          child: refreshing ? const LinearProgressIndicator(minHeight: 2, color: AppColors.primaryDark) : null,
        ),
        if (error != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.errorBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 16, color: AppColors.error),
                const SizedBox(width: 8),
                Expanded(child: Text(error!, style: const TextStyle(fontSize: 12, color: AppColors.error))),
                TextButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ),
          ),
        if (info.total > 0)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: PaginationBar(
              page: info.page,
              totalPages: info.totalPages,
              total: info.total,
              limit: info.limit,
              busy: refreshing,
              itemLabel: itemLabel,
              onPageChanged: onPageChanged,
              onLimitChanged: onLimitChanged,
            ),
          ),
      ],
    );
  }
}
