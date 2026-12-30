import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('PR21 · unas credenciales incorrectas avisan y permiten reintentar', (
    tester,
  ) async {
    await pumpWalletApp(
      tester,
      auth: DemoAuthRepository(latency: Duration.zero),
    );

    await submitLogin(
      tester,
      email: DemoAuthRepository.demoEmail,
      password: 'incorrecta',
    );
    await settle(tester);

    expect(find.text(AuthErrorMessages.invalidCredentials), findsOneWidget);
    expect(find.byType(WalletHomePage), findsNothing);

    await submitLogin(
      tester,
      email: DemoAuthRepository.demoEmail,
      password: DemoAuthRepository.demoPassword,
    );
    await settle(tester);

    expect(find.byType(WalletHomePage), findsOneWidget);
  });
}
