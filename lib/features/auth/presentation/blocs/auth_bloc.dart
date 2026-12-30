import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

/// Bloc que gobierna la sesión del usuario.
///
/// Responsabilidades:
/// - restaurar la sesión al arrancar (`AuthStarted`);
/// - iniciar sesión, registrarse y cerrar sesión;
/// - traducir errores del repositorio a mensajes de [AuthErrorMapper];
/// - mantener la sesión sincronizada con `authStateChanges`.
///
/// No conoce `BuildContext`, widgets ni GoRouter. El guardián de rutas lee su
/// estado y reacciona a sus emisiones.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository repository})
    : _repository = repository,
      super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthSignOutRequested>(_onSignOut);
  }

  final AuthRepository _repository;

  /// Restaura la sesión y sigue los cambios del proveedor.
  ///
  /// `emit.forEach` mantiene la escucha mientras el bloc esté abierto: `close`
  /// la cancela sin una suscripción manual. No se pasa `onError`, de modo que
  /// un error del stream cancela la escucha y llega al `catch`.
  Future<void> _onStarted(
    AuthStarted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await emit.forEach<AppUser?>(
        _repository.authStateChanges(),
        onData: _stateFor,
      );
    } catch (error, stackTrace) {
      _fail(error, stackTrace, emit);
    }
  }

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.signIn(
        email: event.email,
        password: event.password,
      );
      _emitUser(user, emit);
    } catch (error, stackTrace) {
      _fail(error, stackTrace, emit);
    }
  }

  Future<void> _onSignUp(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.signUp(
        email: event.email,
        password: event.password,
      );
      _emitUser(user, emit);
    } catch (error, stackTrace) {
      _fail(error, stackTrace, emit);
    }
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _repository.signOut();
      _emitUser(null, emit);
    } catch (error, stackTrace) {
      _fail(error, stackTrace, emit);
    }
  }

  static AuthState _stateFor(AppUser? user) =>
      user == null ? const AuthUnauthenticated() : AuthAuthenticated(user);

  /// Emite el estado de sesión solo si cambió. Evita estados duplicados cuando
  /// el repositorio también notifica el cambio por `authStateChanges`.
  void _emitUser(
    AppUser? user,
    Emitter<AuthState> emit,
  ) {
    if (emit.isDone) return;
    final next = _stateFor(user);
    if (state != next) emit(next);
  }

  /// Reporta el error original a `Bloc.observer` y emite el mensaje traducido.
  void _fail(Object error, StackTrace stackTrace, Emitter<AuthState> emit) {
    addError(error, stackTrace);
    if (emit.isDone) return;
    emit(AuthFailure(AuthErrorMapper.messageFor(error)));
  }
}
