import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../core/providers.dart';
import '../core/strings.dart';
import 'common.dart';

String _hash(String pin, String salt) {
  var bytes = utf8.encode('$salt:$pin');
  for (var i = 0; i < 20000; i++) {
    bytes = Uint8List.fromList(sha256.convert(bytes).bytes);
  }
  return base64Encode(bytes);
}

/// Stored form is "salt:hash"; the PIN itself is never saved.
String sealPin(String pin) {
  final random = Random.secure();
  final salt =
      base64Encode(List.generate(16, (_) => random.nextInt(256)));
  return '$salt:${_hash(pin, salt)}';
}

bool checkPin(String pin, String stored) {
  final parts = stored.split(':');
  return parts.length == 2 && _hash(pin, parts[0]) == parts[1];
}

class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.title, required this.onPin, this.extra});

  final String title;

  /// Returns false to show the wrong PIN message.
  final bool Function(String) onPin;
  final Widget? extra;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  bool _wrong = false;

  void _tap(String digit) {
    setState(() {
      _wrong = false;
      _pin += digit;
    });
    if (_pin.length == 4) {
      final ok = widget.onPin(_pin);
      if (mounted) {
        setState(() {
          _pin = '';
          _wrong = !ok;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(widget.title),
        const SizedBox(height: 12),
        Text('●' * _pin.length + '○' * (4 - _pin.length),
            style: const TextStyle(fontSize: 28)),
        Text(_wrong ? context.tr('wrongPin') : ''),
        SizedBox(
          width: 260,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(alignment: WrapAlignment.center, children: [
              for (final d in '1234567890'.split(''))
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: OutlinedButton(
                    onPressed: () => _tap(d),
                    child: Text(d, style: const TextStyle(fontSize: 22)),
                  ),
                ),
            ]),
          ),
        ),
        if (widget.extra != null) widget.extra!,
      ]),
    );
  }
}

class NewPinPage extends StatelessWidget {
  const NewPinPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: PinPad(
          title: context.tr('newPin'),
          onPin: (pin) {
            Navigator.pop(context, sealPin(pin));
            return true;
          },
        ),
      );
}

class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  late bool _locked =
      ref.read(settingsProvider)['pin']?.isNotEmpty ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) coveredByOther = false;
    if (state == AppLifecycleState.paused &&
        !coveredByOther &&
        (ref.read(settingsProvider)['pin']?.isNotEmpty ?? false)) {
      setState(() => _locked = true);
    }
  }

  Future<void> _biometric() async {
    final reason = context.tr('unlock');
    coveredByOther = true;
    try {
      final ok = await LocalAuthentication().authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(biometricOnly: true),
      );
      if (ok && mounted) setState(() => _locked = false);
    } catch (_) {
      // No biometrics available: the PIN still works.
    }
    coveredByOther = false;
  }

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(settingsProvider)['pin'] ?? '';
    return Stack(children: [
      widget.child,
      if (_locked)
        Positioned.fill(
          child: Material(
            child: PinPad(
              title: context.tr('enterPin'),
              onPin: (pin) {
                final ok = checkPin(pin, stored);
                if (ok) setState(() => _locked = false);
                return ok;
              },
              extra: IconButton(
                iconSize: 44,
                icon: const Icon(Icons.fingerprint),
                onPressed: _biometric,
              ),
            ),
          ),
        ),
    ]);
  }
}
