import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/errors/auth_exception.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

/// Pruebas propias del Hito 2: fallos que la aceptación no cubre.
void main() {
  group('AuthBloc · fallos', () {
    blocTest<AuthBloc, AuthState>(
      'PR4 · un error en authStateChanges emite el mensaje traducido',
      build: () => AuthBloc(
        repository: _FailingAuthRepository(
          const AuthException('network-request-failed'),
        ),
      ),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [
        const AuthLoading(),
        const AuthFailure(AuthErrorMessages.network),
      ],
      errors: () => [isA<AuthException>()],
    );

    blocTest<AuthBloc, AuthState>(
      'PR4 · un StateError al iniciar sesión no deja la pantalla en carga',
      build: () => AuthBloc(
        repository: _FailingAuthRepository(StateError('sin usuario')),
      ),
      act: (bloc) => bloc.add(
        const AuthSignInRequested(
          email: 'demo@unsaac.edu.pe',
          password: 'cualquiera',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthFailure(AuthErrorMessages.unknown),
      ],
      errors: () => [isA<StateError>()],
    );
  });
}

/// Falla en todas las operaciones con el error indicado.
class _FailingAuthRepository implements AuthRepository {
  _FailingAuthRepository(this.error);

  final Object error;

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.error(error);

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async => throw error;

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
  }) async => throw error;

  @override
  Future<void> signOut() async => throw error;
}
