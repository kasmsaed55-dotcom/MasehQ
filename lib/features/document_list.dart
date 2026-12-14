import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import '../domain/document.dart';
import 'common.dart';
import 'ocr_page.dart';
import 'pages_page.dart';

class DocumentList extends ConsumerWidget {
  const DocumentList({super.key, required this.filter, this.grid = false});

  final bool Function(Document) filter;
  final bool grid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(documentsProvider);
    if (state.isLoading && !state.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.hasError) return Center(child: Text(context.tr('error')));
    final docs = state.requireValue.where(filter).toList();
    if (docs.isEmpty) return Center(child: Text(context.tr('empty')));
    final repo = ref.read(repositoryProvider);

    Widget thumb(Document d) => Image.file(
          repo.fileOf(d.thumb),
          fit: BoxFit.cover,
          cacheWidth: 300,
          errorBuilder: (_, __, ___) => const Icon(Icons.description),
        );
    String info(Document d) =>
        '${d.pages} ${context.tr('pages')} • ${(d.size / 1024).ceil()} KB';

    if (grid) {
      return GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          childAspectRatio: .75,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: docs.length,
        itemBuilder: (_, i) => Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _open(context, ref, docs[i]),
            onLongPress: () => _menu(context, ref, docs[i]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: thumb(docs[i])),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(docs[i].name,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: docs.length,
      itemBuilder: (_, i) => ListTile(
        leading: SizedBox(width: 48, height: 60, child: thumb(docs[i])),
        title: Text(docs[i].name),
        subtitle: Text(info(docs[i])),
        trailing: IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () => _menu(context, ref, docs[i]),
        ),
        onTap: () => _open(context, ref, docs[i]),
      ),
    );
  }

  void _open(BuildContext context, WidgetRef ref, Document d) {
    if (d.deleted) {
      _menu(context, ref, d);
      return;
    }
    final file = ref.read(repositoryProvider).fileOf(d.file);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(d.name)),
        body: PdfPreview(
          build: (_) => file.readAsBytes(),
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
          pdfFileName: '${d.name}.pdf',
        ),
      ),
    ));
  }

  Future<void> _menu(BuildContext context, WidgetRef ref, Document d) async {
    final docs = ref.read(documentsProvider.notifier);
    final file = ref.read(repositoryProvider).fileOf(d.file);
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final key in d.deleted
                ? ['restore', 'purge']
                : ['share', 'edit', 'ocr', 'images', 'rename', 'favorite', 'delete'])
              ListTile(
                title: Text(context.tr(key)),
                onTap: () => Navigator.pop(sheet, key),
              ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'edit':
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PagesPage(document: d)));
      case 'ocr':
        await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => OcrPage(document: d)));
      case 'images':
        await runBusy(context, () async => shareFiles(await rasterize(file)));
      case 'share':
        coveredByOther = true;
        await Printing.sharePdf(
          bytes: await file.readAsBytes(),
          filename: '${d.name.replaceAll(RegExp(r'[/\\:*?"<>|]'), '-')}.pdf',
        );
      case 'rename':
        final name = await _askName(context, d.name);
        if (name != null) await docs.save(d.copyWith(name: name));
      case 'favorite':
        await docs.save(d.copyWith(favorite: !d.favorite));
      case 'delete':
        await docs.save(d.copyWith(deleted: true));
      case 'restore':
        await docs.save(d.copyWith(deleted: false));
      case 'purge':
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(context.tr('purgeAsk')),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text(context.tr('cancel'))),
              FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(context.tr('purge'))),
            ],
          ),
        );
        if (ok == true) await docs.purge(d);
    }
  }

  Future<String?> _askName(BuildContext context, String current) {
    var value = current;
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.tr('name')),
        content: TextFormField(
          initialValue: current,
          autofocus: true,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(context.tr('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(
                  dialog, value.trim().isEmpty ? null : value.trim()),
              child: Text(context.tr('save'))),
        ],
      ),
    );
  }
}
