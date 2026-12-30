import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('PR14 · AuthLoading no reconstruye toda la aplicación', (
    tester,
  ) async {
    await pumpWalletApp(
      tester,
      auth: DemoAuthRepository(latency: const Duration(milliseconds: 50)),
    );
    final before = tester.widget<MaterialApp>(find.byType(MaterialApp));

    await submitLogin(
      tester,
      email: DemoAuthRepository.demoEmail,
      password: DemoAuthRepository.demoPassword,
    );
    await tester.pump();

    // El botón confirma que la app está en AuthLoading.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)),
      same(before),
      reason: 'MaterialApp solo debe reconstruirse si cambia el usuario.',
    );

    await settle(tester);
    expect(find.byType(WalletHomePage), findsOneWidget);
  });
}
