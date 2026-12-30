import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Abre la aplicación completa con dobles deterministas, sin red.
Future<void> pumpWalletApp(
  WidgetTester tester, {
  required AuthRepository auth,
  WalletRepository? wallet,
}) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    WalletApp(
      dependencies: AppDependencies.demo(
        authRepository: auth,
        walletRepository: wallet,
      ),
    ),
  );
  await settle(tester);
}

/// Repositorio demo con la sesión ya iniciada.
Future<DemoAuthRepository> signedInAuth() async {
  final auth = DemoAuthRepository(latency: Duration.zero);
  await auth.signIn(
    email: DemoAuthRepository.demoEmail,
    password: DemoAuthRepository.demoPassword,
  );
  return auth;
}

/// Avanza segundo y medio en pasos cortos, sin exigir que terminen todas las
/// animaciones (un campo con foco mantiene activo el cursor).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Escribe las credenciales en la pantalla de acceso y las envía.
Future<void> submitLogin(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.enterText(find.byKey(const ValueKey('auth-email')), email);
  await tester.enterText(find.byKey(const ValueKey('auth-password')), password);
  await tester.tap(find.byKey(const ValueKey('auth-submit')));
}
