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

  test('Android manifest registers the home-screen task widget', () {
    final File manifest = File('android/app/src/main/AndroidManifest.xml');
    final String xml = manifest.readAsStringSync();

    expect(xml, contains('TaskWidgetProvider'));
    expect(xml, contains('android.appwidget.action.APPWIDGET_UPDATE'));
    expect(xml, contains('android.appwidget.provider'));
    expect(xml, contains('@xml/creamtask_widget_info'));
  });

  test('home-screen widget metadata and layout exist', () {
    final File info = File(
      'android/app/src/main/res/xml/creamtask_widget_info.xml',
    );
    final File layout = File(
      'android/app/src/main/res/layout/creamtask_widget.xml',
    );
    final File provider = File(
      'android/app/src/main/kotlin/app/creamtask/app/TaskWidgetProvider.kt',
    );

    expect(info.existsSync(), isTrue);
    expect(layout.existsSync(), isTrue);
    expect(provider.existsSync(), isTrue);

    final String infoXml = info.readAsStringSync();
    expect(infoXml, contains('@layout/creamtask_widget'));
    expect(infoXml, contains('updatePeriodMillis'));
    expect(infoXml, contains('minWidth'));
    expect(infoXml, contains('minHeight'));
  });

  test('adaptive launcher icon uses the new logo bitmap foreground', () {
    final File foreground = File(
      'android/app/src/main/res/drawable/ic_launcher_foreground.xml',
    );
    final File background = File(
      'android/app/src/main/res/drawable/ic_launcher_background.xml',
    );
    final File launcher = File(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
    );
    final File round = File(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml',
    );
    final File legacy = File(
      'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
    );

    expect(foreground.existsSync(), isTrue);
    expect(foreground.readAsStringSync(), contains('<bitmap'));
    expect(background.existsSync(), isTrue);
    final String bg = background.readAsStringSync();
    expect(bg.toLowerCase(), contains('#fbc00d'));

    expect(launcher.existsSync(), isTrue);
    final String launcherXml = launcher.readAsStringSync();
    expect(launcherXml, contains('@drawable/ic_launcher_background'));
    expect(launcherXml, contains('@drawable/ic_launcher_foreground'));
    expect(round.existsSync(), isTrue);
    expect(legacy.existsSync(), isTrue);
  });

  test('splash uses a cream background and the Android 12+ splash API', () {
    final File launch = File(
      'android/app/src/main/res/drawable/launch_background.xml',
    );
    final File v21 = File(
      'android/app/src/main/res/drawable-v21/launch_background.xml',
    );
    final File v31 = File(
      'android/app/src/main/res/values-v31/styles.xml',
    );
    final File nightV31 = File(
      'android/app/src/main/res/values-night-v31/styles.xml',
    );

    expect(launch.readAsStringSync(), contains('@color/ic_launcher_background'));
    expect(v21.readAsStringSync(), contains('@color/ic_launcher_background'));

    expect(v31.existsSync(), isTrue);
    expect(v31.readAsStringSync(), contains('windowSplashScreenBackground'));
    expect(nightV31.existsSync(), isTrue);
    expect(
      nightV31.readAsStringSync(),
      contains('windowSplashScreenBackground'),
    );
  });
}
