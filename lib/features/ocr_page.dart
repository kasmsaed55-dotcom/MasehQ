import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:path/path.dart' as p;

import '../core/providers.dart';
import '../core/strings.dart';
import '../domain/document.dart';
import 'common.dart';

class OcrPage extends ConsumerStatefulWidget {
  const OcrPage({super.key, required this.document});

  final Document document;

  @override
  ConsumerState<OcrPage> createState() => _OcrPageState();
}

class _OcrPageState extends ConsumerState<OcrPage> {
  late final _text = TextEditingController(text: widget.document.text);
  late bool _busy = widget.document.text.isEmpty;
  String _progress = '';

  @override
  void initState() {
    super.initState();
    if (_busy) _recognise();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _recognise() async {
    try {
      final file =
          ref.read(repositoryProvider).fileOf(widget.document.file);
      final pages = await rasterize(file, dpi: 220);
      final result = StringBuffer();
      for (var i = 0; i < pages.length; i++) {
        if (!mounted) return;
        setState(() => _progress = '${i + 1} / ${pages.length}');
        result.writeln(await FlutterTesseractOcr.extractText(
          pages[i],
          language: 'ara+eng',
          args: {'preserve_interword_spaces': '1'},
        ));
      }
      if (!mounted) return;
      _text.text = result.toString().trim();
      await _store();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _store() => ref
      .read(documentsProvider.notifier)
      .save(widget.document.copyWith(text: _text.text));

  Future<void> _share() async {
    final path = p.join(
        p.dirname(ref.read(repositoryProvider).dir.path), 'text.txt');
    await writeText(path, _text.text);
    await shareFiles([path]);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (_, __) {
        if (!_busy) _store();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('ocr')),
          actions: [
            IconButton(
              tooltip: context.tr('copy'),
              icon: const Icon(Icons.copy),
              onPressed: _busy
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: _text.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.tr('copied'))));
                    },
            ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _busy ? null : _share,
            ),
          ],
        ),
        body: _busy
            ? Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(_progress),
                ]),
              )
            : Column(children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(context.tr('ocrNote')),
                ),
                Expanded(
                  child: TextField(
                    controller: _text,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                        contentPadding: EdgeInsets.all(12)),
                  ),
                ),
              ]),
      ),
    );
  }
}
