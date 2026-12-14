import 'dart:io';

import 'package:flutter/material.dart';

import '../core/strings.dart';
import 'render.dart';

/// The user drags to place a signature drawn in a pad, then saves the page.
class SignPage extends StatefulWidget {
  const SignPage({super.key, required this.image});

  final String image;

  @override
  State<SignPage> createState() => _SignPageState();
}

class _SignPageState extends State<SignPage> {
  final _strokes = <List<Offset>>[];
  Size? _imageSize;
  Offset _position = const Offset(.55, .8); // fraction of the page
  double _width = .35; // fraction of the page width
  static const _pad = Size(300, 150);

  @override
  void initState() {
    super.initState();
    loadImage(widget.image).then((image) {
      if (mounted) {
        setState(() => _imageSize =
            Size(image.width.toDouble(), image.height.toDouble()));
      }
      image.dispose();
    });
  }

  Future<void> _save() async {
    final size = _imageSize!;
    final image = await loadImage(widget.image);
    final path = await paintToJpg(size.width.round(), size.height.round(),
        (canvas) {
      canvas.drawImage(image, Offset.zero, Paint());
      canvas.translate(
          _position.dx * size.width, _position.dy * size.height);
      canvas.scale(_width * size.width / _pad.width);
      _Ink(_strokes).paint(canvas, _pad);
    });
    image.dispose();
    if (mounted) Navigator.pop(context, path);
  }

  @override
  Widget build(BuildContext context) {
    final size = _imageSize;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('sign')), actions: [
        IconButton(
          icon: const Icon(Icons.check),
          onPressed: size == null || _strokes.isEmpty ? null : _save,
        ),
      ]),
      body: size == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: size.width / size.height,
                    child: LayoutBuilder(builder: (_, box) {
                      return GestureDetector(
                        onPanUpdate: (d) => setState(() => _position += Offset(
                            d.delta.dx / box.maxWidth,
                            d.delta.dy / box.maxHeight)),
                        child: Stack(children: [
                          Positioned.fill(
                              child: Image.file(File(widget.image),
                                  fit: BoxFit.fill)),
                          Positioned(
                            left: _position.dx * box.maxWidth,
                            top: _position.dy * box.maxHeight,
                            width: _width * box.maxWidth,
                            height: _width * box.maxWidth / 2,
                            child: FittedBox(
                              child: CustomPaint(
                                  size: _pad, painter: _Ink(_strokes)),
                            ),
                          ),
                        ]),
                      );
                    }),
                  ),
                ),
              ),
              Slider(
                min: .15,
                max: .8,
                value: _width,
                onChanged: (v) => setState(() => _width = v),
              ),
              Text(context.tr('signHint')),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  width: _pad.width,
                  height: _pad.height,
                  color: Colors.white,
                  child: GestureDetector(
                    // Claim vertical drags too.
                    onVerticalDragStart: (d) => _start(d.localPosition),
                    onVerticalDragUpdate: (d) => _move(d.localPosition),
                    onHorizontalDragStart: (d) => _start(d.localPosition),
                    onHorizontalDragUpdate: (d) => _move(d.localPosition),
                    child: CustomPaint(
                        size: _pad, painter: _Ink(_strokes)),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(_strokes.clear),
                child: Text(context.tr('clear')),
              ),
            ]),
    );
  }

  void _start(Offset point) => setState(() => _strokes.add([point]));
  void _move(Offset point) => setState(() => _strokes.last.add(point));
}

class _Ink extends CustomPainter {
  _Ink(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF10307A)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final point in stroke) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_Ink oldDelegate) => true;
}
