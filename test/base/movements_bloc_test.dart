import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import '../support/test_data.dart';

/// Pruebas propias del Hito 1: casos que la aceptación no cubre.
void main() {
  final summary = WalletSummary(movements: <Movement>[incomeNovember]);

  group('MovementsBloc · ciclo de vida de la escucha', () {
    late _CountingRepository repository;
    late List<int> activeBeforeClose;
    late List<int> cancelledBeforeClose;

    blocTest<MovementsBloc, MovementsState>(
      'PR1 · dos MovementsStarted dejan una sola escucha activa',
      setUp: () => repository = _CountingRepository(summary),
      build: () => MovementsBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        // `verify` se ejecuta con el bloc ya cerrado, cuando toda escucha se
        // canceló. Por eso el conteo se toma aquí, con el bloc abierto.
        activeBeforeClose = List<int>.of(repository.active);
        cancelledBeforeClose = List<int>.of(repository.cancelled);
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(summary),
        const MovementsLoading(),
        MovementsReady(summary),
      ],
      verify: (_) {
        expect(activeBeforeClose, <int>[2], reason: 'Gana la última escucha.');
        expect(cancelledBeforeClose, <int>[1]);
        expect(repository.active, isEmpty, reason: 'close() libera la escucha.');
      },
    );
  });

  group('MovementsBloc · fallos', () {
    blocTest<MovementsBloc, MovementsState>(
      'PR2 · un fallo al vaciar emite clearFailureMessage',
      build: () => MovementsBloc(
        repository: _FailingRepository(Exception('Sin conexión')),
      ),
      seed: () => MovementsReady(summary),
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [
        const MovementsFailure(MovementsBloc.clearFailureMessage),
      ],
      errors: () => [isA<Exception>()],
    );

    blocTest<MovementsBloc, MovementsState>(
      'PR3 · un StateError en la lectura emite fallo y se reporta',
      build: () => MovementsBloc(
        repository: _FailingRepository(StateError('lectura inválida')),
      ),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
      errors: () => [isA<StateError>()],
    );

    blocTest<MovementsBloc, MovementsState>(
      'PR3 · un StateError en la escritura emite fallo y se reporta',
      build: () => MovementsBloc(
        repository: _FailingRepository(StateError('escritura inválida')),
      ),
      seed: () => MovementsReady(summary),
      act: (bloc) => bloc.add(MovementUpdated(incomeNovember)),
      expect: () => [
        const MovementsFailure(MovementsBloc.updateFailureMessage),
      ],
      errors: () => [isA<StateError>()],
    );
  });
}

/// Numera cada escucha de `watchSummary` y registra cuáles siguen abiertas.
class _CountingRepository implements WalletRepository {
  _CountingRepository(this.summary);

  final WalletSummary summary;
  final List<int> active = <int>[];
  final List<int> cancelled = <int>[];
  int _listeners = 0;

  @override
  Stream<WalletSummary> watchSummary() {
    return Stream<WalletSummary>.multi((controller) {
      final id = ++_listeners;
      active.add(id);
      controller.onCancel = () {
        active.remove(id);
        cancelled.add(id);
      };
      controller.add(summary);
    });
  }

  @override
  Future<void> addMovement(Movement movement) async {}

  @override
  Future<void> updateMovement(Movement movement) async {}

  @override
  Future<void> removeMovement(String movementId) async {}

  @override
  Future<void> clearMovements() async {}
}

/// Falla en todas las operaciones con el error indicado.
class _FailingRepository implements WalletRepository {
  _FailingRepository(this.error);

  final Object error;

  @override
  Stream<WalletSummary> watchSummary() => Stream<WalletSummary>.error(error);

  @override
  Future<void> addMovement(Movement movement) async => throw error;

  @override
  Future<void> updateMovement(Movement movement) async => throw error;

  @override
  Future<void> removeMovement(String movementId) async => throw error;

  @override
  Future<void> clearMovements() async => throw error;
}
