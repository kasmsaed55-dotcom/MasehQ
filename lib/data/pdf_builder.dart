import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const pageFormats = <String, PdfPageFormat>{
  'A3': PdfPageFormat.a3,
  'A4': PdfPageFormat.a4,
  'A5': PdfPageFormat.a5,
  'Letter': PdfPageFormat.letter,
  'Legal': PdfPageFormat.legal,
};

/// One image per page.
Future<Uint8List> buildPdf(List<String> images, String size) {
  final format = pageFormats[size] ?? PdfPageFormat.a4;
  return Isolate.run(() async {
    final doc = pw.Document();
    for (final path in images) {
      final image = pw.MemoryImage(await File(path).readAsBytes());
      doc.addPage(pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(12),
        build: (_) =>
            pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
      ));
    }
    return doc.save();
  });
}

/// Front and back of a card on a single A4 sheet.
Future<Uint8List> buildIdSheet(List<String> images) {
  return Isolate.run(() async {
    final doc = pw.Document();
    final cards = [
      for (final path in images.take(2))
        pw.MemoryImage(await File(path).readAsBytes()),
    ];
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (_) => pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          for (final card in cards)
            pw.Padding(
              padding: const pw.EdgeInsets.all(14),
              child: pw.SizedBox(
                width: 125 * PdfPageFormat.mm,
                height: 82 * PdfPageFormat.mm,
                child: pw.Image(card, fit: pw.BoxFit.contain),
              ),
            ),
        ],
      ),
    ));
    return doc.save();
  });
}
