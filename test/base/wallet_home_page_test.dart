import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';

import '../support/app_harness.dart';
import '../support/test_data.dart';

/// Acciones destructivas y estados vacío y de error de la billetera.
void main() {
  testWidgets('PR17 · eliminar exige confirmación', (tester) async {
    await pumpWalletApp(
      tester,
      auth: await signedInAuth(),
      wallet: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [incomeNovember],
      ),
    );

    Future<void> openDeleteDialog() async {
      await tester.tap(find.byTooltip('Acciones del movimiento'));
      await settle(tester);
      await tester.tap(find.text('Eliminar'));
      await settle(tester);
    }

    await openDeleteDialog();
    await tester.tap(find.text('Cancelar'));
    await settle(tester);
    expect(find.text(incomeNovember.title), findsOneWidget);

    await openDeleteDialog();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await settle(tester);
    expect(find.text(incomeNovember.title), findsNothing);
    expect(find.text('Aún no hay movimientos registrados.'), findsOneWidget);
  });

  testWidgets('PR18 · un fallo de lectura se muestra y se puede reintentar', (
    tester,
  ) async {
    final wallet = _FlakyWalletRepository();
    await pumpWalletApp(tester, auth: await signedInAuth(), wallet: wallet);

    expect(find.text(MovementsBloc.loadFailureMessage), findsOneWidget);

    wallet.offline = false;
    await tester.tap(find.text('Reintentar'));
    await settle(tester);

    expect(find.text(MovementsBloc.loadFailureMessage), findsNothing);
    expect(find.text(incomeNovember.title), findsOneWidget);
  });
}

/// Falla al leer mientras [offline] sea verdadero.
class _FlakyWalletRepository extends InMemoryWalletRepository {
  _FlakyWalletRepository()
    : super(latency: Duration.zero, movements: [incomeNovember]);

  bool offline = true;

  @override
  Stream<WalletSummary> watchSummary() => offline
      ? Stream<WalletSummary>.error(Exception('sin conexión'))
      : super.watchSummary();
}
