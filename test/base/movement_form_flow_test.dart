import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_form_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import '../support/app_harness.dart';
import '../support/test_data.dart';

/// `testWidgets` espera diez minutos por defecto. Un límite propio hace que un
/// bloqueo se detecte enseguida.
const Timeout _limit = Timeout(Duration(seconds: 60));

/// Formulario de movimientos dentro de la aplicación completa.
void main() {
  late InMemoryWalletRepository wallet;

  setUp(() {
    wallet = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: sampleMovements,
    );
  });

  /// Lee lo guardado sin salir del reloj simulado de `testWidgets`.
  ///
  /// `watchSummary().first` espera a que se cancele la suscripción. Esa espera
  /// termina fuera del reloj simulado y la prueba queda bloqueada. Aquí `pump`
  /// entrega el valor y la cancelación no se espera.
  Future<List<Movement>> stored(WidgetTester tester) async {
    late WalletSummary summary;
    final subscription = wallet.watchSummary().listen(
      (value) => summary = value,
    );
    await tester.pump();
    unawaited(subscription.cancel());
    return summary.movements;
  }

  testWidgets('PR12 · editar cambia la lista y conserva el id', (tester) async {
    await pumpWalletApp(tester, auth: await signedInAuth(), wallet: wallet);

    await tester.tap(find.text(transportNovemberLate.title));
    await settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('movement-title')),
      'Taxi al aeropuerto',
    );
    await tester.enterText(
      find.byKey(const ValueKey('movement-amount')),
      '180,50',
    );
    await tester.tap(find.byKey(const ValueKey('movement-save')));
    await settle(tester);

    expect(find.byType(MovementFormPage), findsNothing);
    expect(find.text('Taxi al aeropuerto'), findsOneWidget);
    expect(find.text('-S/ 180.50'), findsOneWidget);
    expect(find.text(transportNovemberLate.title), findsNothing);

    final movements = await stored(tester);
    expect(movements, hasLength(sampleMovements.length));
    expect(
      movements.singleWhere((item) => item.id == transportNovemberLate.id),
      transportNovemberLate.copyWith(
        title: 'Taxi al aeropuerto',
        amount: 180.5,
      ),
    );
  }, timeout: _limit);

  testWidgets('PR15 · un formulario inválido avisa y no guarda nada', (
    tester,
  ) async {
    await pumpWalletApp(tester, auth: await signedInAuth(), wallet: wallet);

    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(find.byKey(const ValueKey('movement-amount')), '0');
    await tester.tap(find.byKey(const ValueKey('movement-save')));
    await settle(tester);

    expect(find.byType(MovementFormPage), findsOneWidget);
    expect(
      find.text('Escribe una descripción de al menos 3 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('Ingresa un monto mayor a cero.'), findsOneWidget);
    expect(await stored(tester), hasLength(sampleMovements.length));
  }, timeout: _limit);

  testWidgets('PR16 · editar un movimiento inexistente no crea un duplicado', (
    tester,
  ) async {
    await pumpWalletApp(tester, auth: await signedInAuth(), wallet: wallet);

    GoRouter.of(
      tester.element(find.byType(WalletHomePage)),
    ).go(AppRoutes.movement('no-existe'));
    await settle(tester);

    expect(
      find.text('El movimiento ya no existe. Puede haber sido eliminado.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('movement-save')), findsNothing);
  }, timeout: _limit);
}
