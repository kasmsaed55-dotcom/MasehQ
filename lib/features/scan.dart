import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import '../data/pdf_builder.dart';
import 'common.dart';

Future<void> scan(BuildContext context, WidgetRef ref,
    {bool idSheet = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  final error = context.tr('error');
  final processing = context.tr('processing');
  final base = context.tr(idSheet ? 'idSheet' : 'document');
  final repo = ref.read(repositoryProvider);
  final size = ref.read(settingsProvider)['pageSize'] ?? 'A4';
  final documents = ref.read(documentsProvider.notifier);
  try {
    coveredByOther = true;
    final images = await CunningDocumentScanner.getPictures(
      noOfPages: idSheet ? 2 : 50,
      isGalleryImportAllowed: true,
    );
    if (images == null || images.isEmpty) return;
    messenger.showSnackBar(SnackBar(content: Text(processing)));
    final pdf = idSheet
        ? await buildIdSheet(images)
        : await buildPdf(images, size);
    final now = DateTime.now().toString().substring(0, 16);
    await repo.add('$base $now', pdf, images);
    await documents.reload();
    messenger.hideCurrentSnackBar();
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('$error: $e')));
  }
}
