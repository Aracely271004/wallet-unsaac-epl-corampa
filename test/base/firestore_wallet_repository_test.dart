import 'package:bloc_test/bloc_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import '../support/test_data.dart';

/// Pruebas propias del Hito 3: fallos que la aceptación no cubre.
void main() {
  test('PR7 · actualizar un id inexistente falla y no crea nada', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreWalletRepository(
      firestore: firestore,
      uidProvider: () => 'user-1',
    );

    await expectLater(
      repository.updateMovement(incomeNovember),
      throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'not-found',
        ),
      ),
    );

    final stored = await firestore
        .collection('users')
        .doc('user-1')
        .collection('transactions')
        .get();
    expect(stored.docs, isEmpty);
  });

  test('PR20 · borrar es idempotente y no toca datos de otro usuario', () async {
    final firestore = FakeFirebaseFirestore();
    FirestoreWalletRepository repositoryOf(String uid) =>
        FirestoreWalletRepository(firestore: firestore, uidProvider: () => uid);
    final owner = repositoryOf('user-1');
    final other = repositoryOf('user-2');
    await owner.addMovement(incomeNovember);

    // Mismo id, otra sesión: la ruta cambia y el documento ajeno no existe.
    await other.removeMovement(incomeNovember.id);
    await other.clearMovements();

    final summary = await owner.watchSummary().first;
    expect(summary.movements.single.id, incomeNovember.id);
  });

  blocTest<MovementsBloc, MovementsState>(
    'PR8 · con uid vacío el bloc termina en loadFailureMessage',
    build: () => MovementsBloc(
      repository: FirestoreWalletRepository(
        firestore: FakeFirebaseFirestore(),
        uidProvider: () => '',
      ),
    ),
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [
      const MovementsLoading(),
      const MovementsFailure(MovementsBloc.loadFailureMessage),
    ],
    errors: () => [isA<WalletDataException>()],
  );
}
