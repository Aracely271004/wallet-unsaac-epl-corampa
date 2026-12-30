import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/auth_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

/// PR5 · Sesión y guardián de rutas con la aplicación completa.
void main() {
  testWidgets('PR5 · con sesión previa abre la billetera y bloquea /login', (
    tester,
  ) async {
    await _pumpAppWithSession(tester);

    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(find.byType(AuthPage), findsNothing);

    GoRouter.of(
      tester.element(find.byType(WalletHomePage)),
    ).go(AppRoutes.login);
    await _settle(tester);

    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(find.byType(AuthPage), findsNothing);
  });

  testWidgets('PR5 · cerrar sesión lleva al login y bloquea la billetera', (
    tester,
  ) async {
    await _pumpAppWithSession(tester);

    await tester.tap(find.text('Perfil'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('sign-out')));
    await _settle(tester);

    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.byType(WalletHomePage), findsNothing);

    GoRouter.of(tester.element(find.byType(AuthPage))).go(AppRoutes.wallet);
    await _settle(tester);

    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.byType(WalletHomePage), findsNothing);
  });
}

/// Abre la app con un usuario que ya había iniciado sesión.
Future<void> _pumpAppWithSession(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = DemoAuthRepository(latency: Duration.zero);
  await auth.signIn(
    email: DemoAuthRepository.demoEmail,
    password: DemoAuthRepository.demoPassword,
  );

  await tester.pumpWidget(
    WalletApp(dependencies: AppDependencies.demo(authRepository: auth)),
  );
  await _settle(tester);
}

/// Avanza un segundo en pasos cortos: da tiempo a los blocs, a la redirección
/// y a la transición de página sin depender de que no haya animaciones.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
