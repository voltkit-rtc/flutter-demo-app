import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:voltkit_rtc/voltkit_rtc.dart';

import '../config.dart';
import '../util/toast.dart';

const _channel = MethodChannel('voltkit_live/device');

/// Copies what VoltKit asks for when someone reports an echo or other sound trouble: the phone, its Android version,
/// where the sound plays and how loud, the SDK's echo choices, and its whole diagnostics snapshot. The person then pastes
/// it into a message, with a few words about what they heard.
Future<void> copySoundReport(StreamClient client, {required bool loudspeaker}) async {
  try {
    final d = await client.getDiagnostics();
    Map<Object?, Object?> phone = const {};
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        phone = await _channel.invokeMethod<Map<Object?, Object?>>('device') ?? const {};
      } on PlatformException {
        // The report still has the SDK's side.
      }
    }
    final volume = phone['callVolume'] != null ? '${phone['callVolume']} of ${phone['callVolumeMax']}' : 'unknown';
    final lines = [
      '${Voltkit.appName} sound report',
      'Phone: ${phone['manufacturer'] ?? '?'} ${phone['model'] ?? '?'}, Android ${phone['android'] ?? '?'} (API ${phone['sdk'] ?? '?'})',
      'Sound from: ${phone['route'] ?? 'unknown'} (the app asked for the ${loudspeaker ? 'loudspeaker' : 'earpiece'}), call volume $volume',
      'SDK: voltkit_rtc $sdkVersion',
      // Which canceller runs, the loudspeaker tuning chosen and why, and what the phone's own canceller is.
      for (final name in ['echoCanceller', 'echoSuppression', 'phoneEchoCanceller']) '$name: ${d.audioProcessing[name] ?? 'not recorded'}',
      '',
      'Diagnostics:',
      const JsonEncoder.withIndent('  ').convert(d.toJson()),
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    toast('Sound report copied. Paste it in a message to VoltKit, with what you heard.', ToastKind.success);
  } catch (_) {
    toast('Could not make the sound report.', ToastKind.error);
  }
}
