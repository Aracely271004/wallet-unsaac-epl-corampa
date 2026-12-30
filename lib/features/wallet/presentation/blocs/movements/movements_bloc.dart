import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
///
/// Recibe intenciones ([MovementsEvent]), consulta el repositorio y emite
/// estados ([MovementsState]). No conoce widgets, `BuildContext` ni Firebase:
/// esa separación permite probarlo con `blocTest` en milisegundos.
///
/// El flujo es reactivo: `MovementsStarted` se suscribe a
/// `repository.watchSummary()`; las escrituras (`MovementAdded`,
/// `MovementUpdated`, `MovementRemoved`, `MovementsCleared`) llaman al
/// repositorio y el stream emite el nuevo resumen. El bloc no debe volver a
/// emitir `MovementsReady` por su cuenta después de una escritura.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required WalletRepository repository})
    : _repository = repository,
      super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted, transformer: _restartable());
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
  }

  final WalletRepository _repository;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  /// Inicia la escucha del resumen con `emit.forEach`.
  ///
  /// El handler permanece activo mientras el stream esté vivo, por lo que
  /// puede emitir [MovementsReady] en cada cambio. Los demás eventos se
  /// procesan de forma concurrente (comportamiento por defecto de `Bloc`), de
  /// modo que un alta o una baja no quedan bloqueadas por la escucha.
  ///
  /// No se pasa `onError` a `emit.forEach`: así el primer error cancela la
  /// suscripción y llega al `catch`. Un nuevo [MovementsStarted] reintenta la
  /// carga y, gracias a [_restartable], reemplaza cualquier escucha anterior.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    emit(const MovementsLoading());
    try {
      await emit.forEach<WalletSummary>(
        _repository.watchSummary(),
        onData: MovementsReady.new,
      );
    } catch (error, stackTrace) {
      _fail(error, stackTrace, loadFailureMessage, emit);
    }
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) => _write(
    () => _repository.addMovement(event.movement),
    addFailureMessage,
    emit,
  );

  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) => _write(
    () => _repository.updateMovement(event.movement),
    updateFailureMessage,
    emit,
  );

  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) => _write(
    () => _repository.removeMovement(event.movementId),
    removeFailureMessage,
    emit,
  );

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) => _write(_repository.clearMovements, clearFailureMessage, emit);

  /// Ejecuta una escritura y traduce cualquier fallo a [failureMessage].
  ///
  /// En éxito no emite nada: el stream es la fuente de verdad y notifica el
  /// nuevo resumen.
  Future<void> _write(
    Future<void> Function() operation,
    String failureMessage,
    Emitter<MovementsState> emit,
  ) async {
    try {
      await operation();
    } catch (error, stackTrace) {
      _fail(error, stackTrace, failureMessage, emit);
    }
  }

  /// Reporta el error original y emite el estado de fallo.
  ///
  /// `addError` conserva el error y su traza para `Bloc.observer`, también
  /// cuando es un `Error` de programación. La interfaz solo recibe [message].
  void _fail(
    Object error,
    StackTrace stackTrace,
    String message,
    Emitter<MovementsState> emit,
  ) {
    addError(error, stackTrace);
    if (emit.isDone) return;
    emit(MovementsFailure(message));
  }
}

/// Procesa solo el evento más reciente: uno nuevo cancela el handler anterior.
///
/// Cancelar el stream que devuelve `mapper` cancela el `Emitter` del handler y,
/// con él, la suscripción que `emit.forEach` mantiene abierta.
EventTransformer<E> _restartable<E>() {
  return (events, mapper) => Stream<E>.multi((controller) {
    StreamSubscription<E>? active;
    final source = events.listen(
      (event) {
        active?.cancel();
        active = mapper(event).listen(
          controller.add,
          onError: controller.addError,
        );
      },
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = () async {
      await source.cancel();
      await active?.cancel();
    };
  });
}
