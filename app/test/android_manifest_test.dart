import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release resource rules keep the notification icon drawable', () {
    final File keep = File('android/app/src/main/res/raw/keep.xml');
    expect(keep.existsSync(), isTrue);
    expect(keep.readAsStringSync(), contains('@drawable/ic_notification'));
  });

  test('Android manifest registers the notification action receiver', () {
    final File manifest = File('android/app/src/main/AndroidManifest.xml');
    expect(manifest.existsSync(), isTrue);

    final String xml = manifest.readAsStringSync();
    expect(
      xml,
      contains(
        'com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver',
      ),
      reason:
          'Without this receiver, Mark done / Snooze actions on a reminder '
          'are broadcast to nobody and silently do nothing.',
    );
  });
}
