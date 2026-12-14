import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repository.dart';
import '../domain/document.dart';

final repositoryProvider =
    Provider<Repository>((ref) => throw UnimplementedError());

final initialSettingsProvider =
    Provider<Map<String, String>>((ref) => const {});

class SettingsNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => ref.read(initialSettingsProvider);

  Future<void> set(String key, String value) async {
    state = {...state, key: value};
    await ref.read(repositoryProvider).setSetting(key, value);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, Map<String, String>>(
        SettingsNotifier.new);

class DocumentsNotifier extends AsyncNotifier<List<Document>> {
  @override
  Future<List<Document>> build() => ref.read(repositoryProvider).all();

  Future<void> reload() async =>
      state = AsyncData(await ref.read(repositoryProvider).all());

  Future<void> save(Document d) async {
    await ref.read(repositoryProvider).update(d);
    await reload();
  }

  Future<void> purge(Document d) async {
    await ref.read(repositoryProvider).purge(d);
    await reload();
  }
}

final documentsProvider =
    AsyncNotifierProvider<DocumentsNotifier, List<Document>>(
        DocumentsNotifier.new);
