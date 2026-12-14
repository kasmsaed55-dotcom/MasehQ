import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import 'document_list.dart';
import 'scan.dart';
import 'settings_page.dart';

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int _index = 0;
  String _query = '';
  bool _grid = false;
  bool _busy = false;

  Future<void> _scan({bool idSheet = false}) async {
    if (_busy) return;
    _busy = true;
    await scan(context, ref, idSheet: idSheet);
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    const keys = ['home', 'documents', 'camera', 'tools', 'settings'];
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? 'Q-Scanner Pro' : context.tr(keys[_index])),
        actions: [
          if (_index == 1)
            IconButton(
              icon: Icon(_grid ? Icons.view_list : Icons.grid_view),
              onPressed: () => setState(() => _grid = !_grid),
            ),
          if (_index == 1)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: context.tr('trash'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(context.tr('trash'))),
                    body: DocumentList(filter: (d) => d.deleted),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: switch (_index) {
        1 => Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextFormField(
                initialValue: _query,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: context.tr('search'),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: DocumentList(
                grid: _grid,
                filter: (d) =>
                    !d.deleted &&
                    d.name.toLowerCase().contains(_query.toLowerCase()),
              ),
            ),
          ]),
        3 => ListView(children: [
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text(context.tr('idSheet')),
              subtitle: Text(context.tr('idHint')),
              onTap: () => _scan(idSheet: true),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                  '${context.tr('soon')}: ${context.tr('soonList')}'),
            ),
          ]),
        4 => const SettingsPage(),
        _ => _home(context),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          if (i == 2) {
            _scan();
          } else {
            setState(() => _index = i);
          }
        },
        destinations: [
          for (final (i, icon) in const [
            Icons.home_outlined,
            Icons.folder_outlined,
            Icons.camera_alt,
            Icons.build_outlined,
            Icons.settings_outlined,
          ].indexed)
            NavigationDestination(
              icon: i == 2
                  ? CircleAvatar(
                      radius: 22,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Icon(icon,
                          color: Theme.of(context).colorScheme.onPrimary),
                    )
                  : Icon(icon),
              label: context.tr(keys[i]),
            ),
        ],
      ),
    );
  }

  Widget _home(BuildContext context) {
    final docs = ref.watch(documentsProvider).valueOrNull ?? [];
    final recent = docs.where((d) => !d.deleted).take(10).map((d) => d.id).toSet();
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        TabBar(tabs: [
          Tab(text: context.tr('recent')),
          Tab(text: context.tr('favorites')),
        ]),
        Expanded(
          child: TabBarView(children: [
            DocumentList(filter: (d) => recent.contains(d.id)),
            DocumentList(filter: (d) => !d.deleted && d.favorite),
          ]),
        ),
      ]),
    );
  }
}
