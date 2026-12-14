import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import 'common.dart';
import 'render.dart';

/// Template name to (subject, body) drafts. No seals or signatures are
/// generated: the letter only leaves room for real ones.
const _templates = <String, (String, String)>{
  'request': (
    'طلب',
    'تحية طيبة...\n\nأرجو التفضل بالموافقة على ................\n\nمع فائق الشكر والتقدير.'
  ),
  'admin': (
    '................',
    'تحية طيبة...\n\nنود إعلامكم بأنه ................\n\nللتفضل بالاطلاع واتخاذ ما يلزم.\n\nمع التقدير.'
  ),
  'start': (
    'مباشرة',
    'تحية طيبة...\n\nأود إعلامكم بأنني باشرت بالعمل بتاريخ ................\n\nللتفضل بالعلم مع التقدير.'
  ),
  'service': (
    'استمرارية خدمة',
    'تحية طيبة...\n\nنؤيد لكم أن السيد/السيدة ................ مستمر بالخدمة لدينا بعنوان وظيفي ................ ولغاية تاريخه.\n\nمع التقدير.'
  ),
};

class LetterPage extends ConsumerStatefulWidget {
  const LetterPage({super.key});

  @override
  ConsumerState<LetterPage> createState() => _LetterPageState();
}

class _LetterPageState extends ConsumerState<LetterPage> {
  final _fields = {
    for (final k in ['header', 'number', 'date', 'to', 'subject', 'body', 'applicant'])
      k: TextEditingController()
  };
  late String _template;
  late String _frame;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _template = settings['template'] ?? 'request';
    _frame = settings['frame'] ?? 'single';
    _fields['header']!.text = settings['header'] ?? '';
    final now = DateTime.now();
    _fields['date']!.text = '${now.year}/${now.month}/${now.day}';
    _apply(_template);
  }

  void _apply(String key) {
    _template = key;
    final (subject, body) = _templates[key]!;
    _fields['subject']!.text = subject;
    _fields['body']!.text = body;
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final v = {for (final e in _fields.entries) e.key: e.value.text.trim()};
    const w = 1240.0, h = 1754.0, m = 110.0, inner = w - 2 * m;
    final header = layoutText(v['header']!, inner, 30,
        align: TextAlign.center, bold: true);
    final meta = layoutText(
        'العدد: ${v['number']}\nالتاريخ: ${v['date']}', inner, 28,
        align: TextAlign.left);
    final to = layoutText(
        v['to']!.isEmpty ? '' : 'إلى / ${v['to']}', inner, 34, bold: true);
    final subject = layoutText('م / ${v['subject']}', inner, 34,
        align: TextAlign.center, bold: true);
    final body = layoutText(v['body']!, inner, 32, align: TextAlign.justify);
    final sign = layoutText(
        'التوقيع:\nالاسم: ${v['applicant']}', 420, 30,
        align: TextAlign.center);
    final total = m + header.height + meta.height + to.height +
        subject.height + body.height + sign.height + 160;
    if (total > h - m) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('tooLong'))));
      return;
    }
    final settings = ref.read(settingsProvider.notifier);
    final done = context.tr('saved');
    final name = '${context.tr(_template)} ${v['date']!.replaceAll('/', '-')}';
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    await runBusy(context, () async {
      await settings.set('template', _template);
      await settings.set('frame', _frame);
      await settings.set('header', v['header']!);
      final path = await paintToJpg(w.toInt(), h.toInt(), (canvas) {
        canvas.drawColor(Colors.white, BlendMode.src);
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
        if (_frame != 'none') {
          canvas.drawRect(const Rect.fromLTRB(40, 40, w - 40, h - 40), line);
        }
        if (_frame == 'double') {
          canvas.drawRect(const Rect.fromLTRB(54, 54, w - 54, h - 54), line);
        }
        var y = m;
        for (final (painter, gap) in [
          (header, 30.0),
          (meta, 20.0),
          (to, 10.0),
          (subject, 30.0),
          (body, 60.0),
        ]) {
          painter.paint(canvas, Offset(m, y));
          y += painter.height + gap;
        }
        sign.paint(canvas, Offset(m, y));
      });
      await saveDocument(ref, name, [path]);
      ok = true;
    });
    if (ok) messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context) {
    Widget choice(String label, String value, List<String> options,
            void Function(String) onChanged) =>
        ListTile(
          title: Text(context.tr(label)),
          trailing: DropdownButton<String>(
            value: value,
            items: [
              for (final o in options)
                DropdownMenuItem(value: o, child: Text(context.tr(o))),
            ],
            onChanged: (v) => setState(() => onChanged(v!)),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('letter')), actions: [
        TextButton(onPressed: _save, child: Text(context.tr('save'))),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          choice('template', _template, _templates.keys.toList(), _apply),
          choice('frame', _frame, const ['none', 'single', 'double'],
              (v) => _frame = v),
          for (final e in _fields.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: e.value,
                minLines: e.key == 'body' ? 6 : 1,
                maxLines: e.key == 'body' || e.key == 'header' ? null : 1,
                decoration: InputDecoration(
                  labelText: context.tr(e.key),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
