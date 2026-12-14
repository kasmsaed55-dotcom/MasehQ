import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import '../domain/document.dart';
import 'common.dart';
import 'render.dart';
import 'sign_page.dart';

/// Reorder, rotate, delete, duplicate, filter and sign pages.
/// The result is always saved as a new document; the original is kept.
class PagesPage extends ConsumerStatefulWidget {
  const PagesPage({super.key, required this.document});

  final Document document;

  @override
  ConsumerState<PagesPage> createState() => _PagesPageState();
}

class _PagesPageState extends ConsumerState<PagesPage> {
  List<({int id, String path})>? _pages;
  int _nextId = 0;
  final _watermark = TextEditingController();
  bool _numbers = false;
  int _quality = 85;

  @override
  void initState() {
    super.initState();
    final file = ref.read(repositoryProvider).fileOf(widget.document.file);
    rasterize(file, dpi: 180).then((paths) {
      if (mounted) {
        setState(() => _pages = [
              for (final path in paths) (id: _nextId++, path: path)
            ]);
      }
    }, onError: (Object e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    });
  }

  @override
  void dispose() {
    _watermark.dispose();
    super.dispose();
  }

  Future<void> _action(int index, String action) async {
    final pages = _pages!;
    final page = pages[index];
    switch (action) {
      case 'delete':
        setState(() => pages.removeAt(index));
      case 'duplicate':
        setState(() =>
            pages.insert(index + 1, (id: _nextId++, path: page.path)));
      case 'extract':
        await runBusy(
            context,
            () => saveDocument(ref,
                '${widget.document.name} (${index + 1})', [page.path]));
      case 'sign':
        final path = await Navigator.of(context).push<String>(
            MaterialPageRoute(builder: (_) => SignPage(image: page.path)));
        if (path != null && mounted) {
          setState(() => pages[index] = (id: page.id, path: path));
        }
      default:
        await runBusy(context, () async {
          final path = await transform(page.path, action);
          setState(() => pages[index] = (id: page.id, path: path));
        });
    }
  }

  Future<void> _save() async {
    final pages = _pages!;
    final done = context.tr('saved');
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    var ok = false;
    await runBusy(context, () async {
      final results = <String>[];
      for (var i = 0; i < pages.length; i++) {
        results.add(await finishPage(
          pages[i].path,
          watermark: _watermark.text.trim(),
          number: _numbers ? '${i + 1} / ${pages.length}' : '',
          quality: _quality,
        ));
      }
      await saveDocument(ref, '${widget.document.name} +', results);
      ok = true;
    });
    if (ok) {
      messenger.showSnackBar(SnackBar(content: Text(done)));
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('edit')), actions: [
        TextButton(
          onPressed: pages == null || pages.isEmpty ? null : _save,
          child: Text(context.tr('save')),
        ),
      ]),
      body: pages == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Expanded(
                child: ReorderableListView.builder(
                  itemCount: pages.length,
                  onReorder: (from, to) => setState(() {
                    final page = pages.removeAt(from);
                    pages.insert(to > from ? to - 1 : to, page);
                  }),
                  itemBuilder: (_, i) => ListTile(
                    key: ValueKey(pages[i].id),
                    leading: SizedBox(
                      width: 56,
                      height: 72,
                      child: Image.file(File(pages[i].path), cacheWidth: 200),
                    ),
                    title: Text('${i + 1}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (a) => _action(i, a),
                      itemBuilder: (_) => [
                        for (final key in const [
                          'rotate',
                          'enhance',
                          'gray',
                          'bw',
                          'sign',
                          'duplicate',
                          'extract',
                          'delete',
                        ])
                          PopupMenuItem(
                              value: key, child: Text(context.tr(key))),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _watermark,
                  decoration:
                      InputDecoration(labelText: context.tr('watermark')),
                ),
              ),
              SwitchListTile(
                title: Text(context.tr('numbers')),
                value: _numbers,
                onChanged: (v) => setState(() => _numbers = v),
              ),
              ListTile(
                title: Text(context.tr('quality')),
                trailing: DropdownButton<int>(
                  value: _quality,
                  items: [
                    for (final (value, key) in const [
                      (55, 'low'),
                      (85, 'medium'),
                      (96, 'high')
                    ])
                      DropdownMenuItem(
                          value: value, child: Text(context.tr(key))),
                  ],
                  onChanged: (v) => setState(() => _quality = v!),
                ),
              ),
            ]),
    );
  }
}
