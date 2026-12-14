import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/document.dart';

class Repository {
  Repository._(this._db, this.dir);

  final Database _db;
  final Directory dir;

  static Future<Repository> open() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = await Directory(p.join(base.path, 'docs')).create(recursive: true);
    final db = await openDatabase(
      p.join(base.path, 'qscanner.db'),
      version: 2,
      onUpgrade: (db, from, _) async {
        if (from < 2) await db.execute("ALTER TABLE documents ADD COLUMN text TEXT NOT NULL DEFAULT ''");
      },
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE documents(id INTEGER PRIMARY KEY AUTOINCREMENT,'
          ' name TEXT NOT NULL, file TEXT NOT NULL, thumb TEXT NOT NULL,'
          ' pages INTEGER NOT NULL, size INTEGER NOT NULL,'
          ' created INTEGER NOT NULL, favorite INTEGER NOT NULL,'
          " deleted INTEGER NOT NULL, text TEXT NOT NULL DEFAULT '')",
        );
        await db.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );
    return Repository._(db, dir);
  }

  File fileOf(String name) => File(p.join(dir.path, name));

  Future<List<Document>> all() async {
    final rows = await _db.query('documents', orderBy: 'created DESC');
    return rows.map(Document.fromMap).toList();
  }

  Future<void> add(String name, Uint8List pdf, List<String> images) async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final file = '$stamp.pdf';
    final thumb = '$stamp.jpg';
    await fileOf(file).writeAsBytes(pdf, flush: true);
    await File(images.first).copy(fileOf(thumb).path);
    await _db.insert(
      'documents',
      Document(
        name: name,
        file: file,
        thumb: thumb,
        pages: images.length,
        size: pdf.length,
        created: DateTime.now(),
      ).toMap(),
    );
  }

  Future<void> update(Document d) =>
      _db.update('documents', d.toMap(), where: 'id = ?', whereArgs: [d.id]);

  Future<void> purge(Document d) async {
    await _db.delete('documents', where: 'id = ?', whereArgs: [d.id]);
    for (final f in [fileOf(d.file), fileOf(d.thumb)]) {
      if (await f.exists()) await f.delete();
    }
  }

  Future<Map<String, String>> settings() async {
    final rows = await _db.query('settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  Future<void> setSetting(String key, String value) => _db.insert(
        'settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
}
