import 'package:flutter_test/flutter_test.dart';
import 'package:q_scanner_pro/core/strings.dart';
import 'package:q_scanner_pro/domain/document.dart';

void main() {
  test('document survives a database round trip', () {
    final d = Document(
      name: 'كتاب',
      file: 'a.pdf',
      thumb: 'a.jpg',
      pages: 2,
      size: 10,
      created: DateTime(2026, 1, 1),
      favorite: true,
    );
    expect(Document.fromMap(d.toMap()).toMap(), d.toMap());
  });

  test('every string has Arabic and English', () {
    for (final v in strings.values) {
      expect(v.length, 2);
    }
  });
}
