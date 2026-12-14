import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/strings.dart';
import 'common.dart';
import 'letter_page.dart';
import 'qr_pages.dart';

class ToolsPage extends ConsumerWidget {
  const ToolsPage({super.key, required this.onIdSheet});

  final VoidCallback onIdSheet;

  /// Imports one PDF, or merges several in the order they were picked.
  Future<void> _import(BuildContext context, WidgetRef ref,
      {required bool merge}) async {
    coveredByOther = true;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: merge,
    );
    if (picked == null || !context.mounted) return;
    final done = context.tr('saved');
    final messenger = ScaffoldMessenger.of(context);
    final name = picked.files.first.name.replaceAll('.pdf', '');
    await runBusy(context, () async {
      final pages = <String>[];
      for (final path in picked.paths.whereType<String>()) {
        pages.addAll(await rasterize(File(path)));
      }
      await saveDocument(ref, merge ? '$name +' : name, pages);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget tool(IconData icon, String key, VoidCallback onTap) => ListTile(
          leading: Icon(icon),
          title: Text(context.tr(key)),
          onTap: onTap,
        );
    void open(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));

    return ListView(children: [
      tool(Icons.badge_outlined, 'idSheet', onIdSheet),
      tool(Icons.description_outlined, 'letter', () => open(const LetterPage())),
      tool(Icons.merge_type, 'merge', () => _import(context, ref, merge: true)),
      tool(Icons.file_open_outlined, 'import',
          () => _import(context, ref, merge: false)),
      tool(Icons.qr_code_scanner, 'qrRead', () => open(const QrReadPage())),
      tool(Icons.qr_code, 'qrMake', () => open(const QrMakePage())),
      const Divider(),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Text('${context.tr('soon')}: ${context.tr('soonList')}'),
      ),
    ]);
  }
}
