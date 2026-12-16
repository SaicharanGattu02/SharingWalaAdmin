import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'admin_sidebar.dart';

class AdminSearch extends StatefulWidget {
  const AdminSearch({super.key});
  @override
  State<AdminSearch> createState() => _AdminSearchState();
  static Future<void> open(BuildContext context) async {
    final route = await showDialog<String>(
      context: context,
      builder: (_) => const AdminSearch(),
    );
    if (context.mounted && route != null) context.go(route);
  }
}

class _AdminSearchState extends State<AdminSearch> {
  final query = ValueNotifier<String>('');
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: query,
    builder: (context, _, _) => _buildContent(context),
  );

  Widget _buildContent(BuildContext context) {
    final words = query.value.trim().toLowerCase().split(RegExp(r'\s+'));
    final results = [
      for (final section in AdminSidebar.sections)
        for (final item in section.items)
          if (words.every(
            '${section.label} ${item.title} ${item.route} ${item.description}'
                .toLowerCase()
                .contains,
          ))
            item,
    ];
    return Dialog(
      insetPadding: const EdgeInsets.all(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 520),
        child: Column(
          children: [
            TextField(
              autofocus: true,
              onChanged: (v) => query.value = v,
              onSubmitted: (_) {
                if (results.isNotEmpty) {
                  Navigator.pop(context, results.first.route);
                }
              },
              decoration: InputDecoration(
                hintText: 'Find a page or task',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? const Center(child: Text('No matching pages'))
                  : ListView.builder(
                      key: ValueKey(query.value),
                      itemCount: results.length,
                      itemBuilder: (context, i) {
                        final item = results[i];
                        return ListTile(
                          leading: Icon(item.icon),
                          title: Text(item.title),
                          subtitle: Text(item.description),
                          onTap: () => Navigator.pop(context, item.route),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }
}
