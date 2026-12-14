import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart' hide Barcode;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/strings.dart';
import 'common.dart';

class QrReadPage extends StatefulWidget {
  const QrReadPage({super.key});

  @override
  State<QrReadPage> createState() => _QrReadPageState();
}

class _QrReadPageState extends State<QrReadPage> {
  String? _value;

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('qrRead'))),
      body: Column(children: [
        Expanded(
          child: MobileScanner(onDetect: (capture) {
            final found = capture.barcodes.firstOrNull?.rawValue;
            if (found != null && found != _value) {
              setState(() => _value = found);
            }
          }),
        ),
        if (value != null)
          ListTile(
            title: SelectableText(value, maxLines: 4),
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () => Clipboard.setData(ClipboardData(text: value)),
            ),
          ),
      ]),
    );
  }
}

class QrMakePage extends StatefulWidget {
  const QrMakePage({super.key});

  @override
  State<QrMakePage> createState() => _QrMakePageState();
}

class _QrMakePageState extends State<QrMakePage> {
  String _value = '';

  Future<void> _share() async {
    final doc = pw.Document()
      ..addPage(pw.Page(
        build: (_) => pw.Center(
          child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: _value,
              width: 250,
              height: 250),
        ),
      ));
    coveredByOther = true;
    await Printing.sharePdf(bytes: await doc.save(), filename: 'qr.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('qrMake')), actions: [
        IconButton(
          icon: const Icon(Icons.share),
          onPressed: _value.isEmpty ? null : _share,
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(onChanged: (v) => setState(() => _value = v)),
        const SizedBox(height: 24),
        if (_value.isNotEmpty)
          Center(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(12),
              child: BarcodeWidget(
                barcode: Barcode.qrCode(),
                data: _value,
                width: 220,
                height: 220,
              ),
            ),
          ),
      ]),
    );
  }
}
