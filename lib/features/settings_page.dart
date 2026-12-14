import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import '../data/pdf_builder.dart';
import 'lock.dart';

const accents = <String, Color>{
  'blue': Color(0xFF1456C8),
  'green': Color(0xFF0B6E4F),
  'purple': Color(0xFF6A3BB5),
  'red': Color(0xFFB3261E),
};

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    Widget choice(String key, String fallback, Map<String, String> options) =>
        ListTile(
          title: Text(context.tr(key)),
          trailing: DropdownButton<String>(
            value: settings[key] ?? fallback,
            items: [
              for (final o in options.entries)
                DropdownMenuItem(value: o.key, child: Text(o.value)),
            ],
            onChanged: (v) => notifier.set(key, v!),
          ),
        );

    return ListView(children: [
      choice('language', 'ar', const {'ar': 'العربية', 'en': 'English'}),
      choice('theme', 'system', {
        for (final k in ['system', 'light', 'dark']) k: context.tr(k),
      }),
      choice('pageSize', 'A4', {for (final k in pageFormats.keys) k: k}),
      ListTile(
        title: Text(context.tr('color')),
        subtitle: Wrap(spacing: 12, children: [
          for (final a in accents.entries)
            IconButton(
              icon: Icon(
                (settings['color'] ?? 'blue') == a.key
                    ? Icons.check_circle
                    : Icons.circle,
                color: a.value,
                size: 32,
              ),
              onPressed: () => notifier.set('color', a.key),
            ),
        ]),
      ),
      SwitchListTile(
        title: Text(context.tr('lock')),
        value: settings['pin']?.isNotEmpty ?? false,
        onChanged: (on) async {
          if (!on) {
            await notifier.set('pin', '');
            return;
          }
          final pin = await Navigator.of(context).push<String>(
              MaterialPageRoute(builder: (_) => const NewPinPage()));
          if (pin != null) await notifier.set('pin', pin);
        },
      ),
      ListTile(title: Text(context.tr('version')), trailing: const Text('1.1.0')),
    ]);
  }
}
