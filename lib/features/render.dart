import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> tempPath(String extension) async {
  final dir = await (await getTemporaryDirectory()).createTemp('work');
  return p.join(dir.path, 'file.$extension');
}

/// Applies a filter or a quarter turn and returns the new image path.
Future<String> transform(String source, String action) async {
  final target = await tempPath('jpg');
  await Isolate.run(() async {
    var image = img.decodeImage(await File(source).readAsBytes())!;
    image = switch (action) {
      'rotate' => img.copyRotate(image, angle: 90),
      'gray' => img.grayscale(image),
      'bw' => img.luminanceThreshold(image, threshold: 0.55),
      'enhance' => img.adjustColor(image, contrast: 1.25, brightness: 1.05),
      _ => image,
    };
    await File(target).writeAsBytes(img.encodeJpg(image, quality: 92));
  });
  return target;
}

/// Draws on a canvas of the given size and writes the result as JPEG.
/// Flutter's text engine is used so that Arabic is shaped correctly.
Future<String> paintToJpg(int width, int height, void Function(Canvas) paint,
    {int quality = 92}) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final rendered = await picture.toImage(width, height);
  final data = await rendered.toByteData(format: ui.ImageByteFormat.rawRgba);
  picture.dispose();
  rendered.dispose();
  final bytes = data!.buffer;
  final target = await tempPath('jpg');
  await Isolate.run(() async {
    final image = img.Image.fromBytes(
        width: width, height: height, bytes: bytes, numChannels: 4);
    await File(target).writeAsBytes(img.encodeJpg(image, quality: quality));
  });
  return target;
}

Future<ui.Image> loadImage(String path) async {
  final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
  return (await codec.getNextFrame()).image;
}

TextPainter layoutText(String text, double width, double size,
    {TextAlign align = TextAlign.right,
    bool bold = false,
    Color color = const Color(0xFF000000)}) {
  return TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        height: 1.6,
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      ),
    ),
    textAlign: align,
    textDirection: TextDirection.rtl,
  )..layout(minWidth: width, maxWidth: width);
}

/// Re-encodes a page, optionally adding a watermark and a page number.
Future<String> finishPage(String source,
    {required String watermark,
    required String number,
    required int quality}) async {
  final image = await loadImage(source);
  final maxWidth = quality < 70 ? 1000.0 : 2480.0;
  final scale = image.width > maxWidth ? maxWidth / image.width : 1.0;
  final w = (image.width * scale).round();
  final h = (image.height * scale).round();
  final result = await paintToJpg(w, h, (canvas) {
    canvas.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..filterQuality = FilterQuality.high,
    );
    if (watermark.isNotEmpty) {
      canvas.save();
      canvas.translate(w / 2, h / 2);
      canvas.rotate(-0.6);
      final painter = layoutText(watermark, w.toDouble(), w / 12,
          align: TextAlign.center, color: const Color(0x55777777));
      painter.paint(canvas, Offset(-w / 2, -painter.height / 2));
      canvas.restore();
    }
    if (number.isNotEmpty) {
      final painter = layoutText(number, w.toDouble(), w / 40,
          align: TextAlign.center);
      painter.paint(canvas, Offset(0, h - painter.height - 8));
    }
  }, quality: quality);
  image.dispose();
  return result;
}
