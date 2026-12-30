import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PR6 · Comprueba las reglas efectivas de `firestore.rules`.
///
/// La prueba de aceptación busca texto en el archivo completo, de modo que un
/// comentario podría satisfacerla. Aquí se eliminan antes los comentarios.
/// Sigue siendo una comprobación estática: no evalúa las reglas.
void main() {
  late String rules;

  setUpAll(() {
    rules = _withoutComments(File('firestore.rules').readAsStringSync());
  });

  test('PR6 · solo se declara la ruta de movimientos del usuario', () {
    final paths = RegExp(r'\bmatch\s+(\S+)')
        .allMatches(rules)
        .map((match) => match.group(1))
        .toList();

    expect(paths, <String>[
      '/databases/{database}/documents',
      '/users/{uid}/transactions/{txId}',
    ]);
    expect(rules, isNot(contains('=**')), reason: 'Sin comodines recursivos.');
  });

  test('PR6 · el único permiso exige sesión y coincidencia de uid', () {
    final permissions = RegExp(r'\ballow\b[^;]*;')
        .allMatches(rules)
        .map((match) => match.group(0)!.replaceAll(RegExp(r'\s+'), ' '))
        .toList();

    expect(permissions, <String>[
      'allow read, write: if request.auth != null && request.auth.uid == uid;',
    ]);
  });

  test('PR6 · una regla escrita en comentarios no cuenta', () {
    const commented = '''
// allow read: if request.auth != null;
/* allow write:
   if request.auth.uid == uid; */
allow read, write: if true;
''';

    expect(_withoutComments(commented).trim(), 'allow read, write: if true;');
  });
}

String _withoutComments(String source) => source
    .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
    .replaceAll(RegExp(r'//[^\n]*'), '');
