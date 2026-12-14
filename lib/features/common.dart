import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import '../data/pdf_builder.dart';

/// True while another activity (camera, picker, share sheet) covers the app,
/// so that coming back from it does not trigger the lock screen.
bool coveredByOther = false;

Future<void> shareFiles(List<String> paths) async {
  coveredByOther = true;
  await Share.shareXFiles([for (final path in paths) XFile(path)]);
}

/// Renders every page of a PDF to a PNG file in a fresh temporary folder.
Future<List<String>> rasterize(File pdf, {double dpi = 150}) async {
  final dir = await (await getTemporaryDirectory()).createTemp('pages');
  final paths = <String>[];
  await for (final page
      in Printing.raster(await pdf.readAsBytes(), dpi: dpi)) {
    final path = p.join(dir.path, 'page${paths.length + 1}.png');
    await File(path).writeAsBytes(await page.toPng());
    paths.add(path);
  }
  return paths;
}

/// Runs a long task behind a blocking progress dialog and reports failures.
Future<void> runBusy(
    BuildContext context, Future<void> Function() task) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final error = context.tr('error');
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  try {
    await task();
    navigator.pop();
  } catch (e) {
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('$error: $e')));
  }
}

/// Saves page images as a new document.
Future<void> saveDocument(
    WidgetRef ref, String name, List<String> images) async {
  final size = ref.read(settingsProvider)['pageSize'] ?? 'A4';
  final repo = ref.read(repositoryProvider);
  final documents = ref.read(documentsProvider.notifier);
  await repo.add(name, await buildPdf(images, size), images);
  await documents.reload();
}

Future<void> writeText(String path, String text) =>
    File(path).writeAsString(text, flush: true);
