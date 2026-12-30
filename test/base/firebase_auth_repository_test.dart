import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUserCredential extends Mock implements UserCredential {}

class _MockUser extends Mock implements User {}

/// Adaptador de Firebase Auth con dobles: sin red ni credenciales reales.
void main() {
  late _MockFirebaseAuth auth;
  late _MockUserCredential credential;

  setUp(() {
    auth = _MockFirebaseAuth();
    credential = _MockUserCredential();
    when(
      () => auth.signInWithEmailAndPassword(
        email: 'ana@example.com',
        password: 'clave-de-prueba',
      ),
    ).thenAnswer((_) async => credential);
  });

  test('PR22 · limpia el correo y devuelve la entidad de dominio', () async {
    final user = _MockUser();
    when(() => user.uid).thenReturn('uid-1');
    when(() => user.email).thenReturn('ana@example.com');
    when(() => credential.user).thenReturn(user);

    final result = await FirebaseAuthRepository(auth: auth).signIn(
      email: ' ana@example.com ',
      password: 'clave-de-prueba',
    );

    expect(result, const AppUser(uid: 'uid-1', email: 'ana@example.com'));
  });

  test('PR22 · una credencial sin usuario no se da por válida', () async {
    when(() => credential.user).thenReturn(null);

    await expectLater(
      FirebaseAuthRepository(auth: auth).signIn(
        email: 'ana@example.com',
        password: 'clave-de-prueba',
      ),
      throwsStateError,
    );
  });
}
