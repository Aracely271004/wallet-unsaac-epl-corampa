import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PR13 · Configuración de release que solo fallaría fuera de debug.
void main() {
  test('PR13 · el manifiesto principal permite red e impide copias', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(manifest, contains('android.permission.INTERNET'));
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('PR13 · el .gitignore raíz excluye firma y configuración privada', () {
    final ignored = File('.gitignore')
        .readAsLinesSync()
        .map((line) => line.trim())
        .toSet();

    expect(
      ignored,
      containsAll(<String>[
        'key.properties',
        '*.jks',
        '*.keystore',
        'google-services.json',
      ]),
    );
  });

  test('PR13 · Gradle lee la firma de key.properties y no la contiene', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    expect(gradle, contains('rootProject.file("key.properties")'));
    expect(gradle, contains('if (hasReleaseKeystore) "release" else "debug"'));
    for (final name in const ['storePassword', 'keyPassword']) {
      expect(gradle, contains('$name = keystoreProperties.getProperty("$name")'));
      expect(gradle, isNot(matches(RegExp('$name\\s*=\\s*"'))));
    }
  });
}
