import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/demo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';

import '../support/test_data.dart';

/// Panel en 320 dp de ancho. Un desborde de diseño hace fallar la prueba.
void main() {
  Future<void> pumpDashboard(
    WidgetTester tester,
    List<Movement> movements,
  ) async {
    // Alto suficiente para que la lista construya también las gráficas.
    tester.view.physicalSize = const Size(320, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<MovementsBloc>(
            create: (_) => MovementsBloc(
              repository: InMemoryWalletRepository(
                latency: Duration.zero,
                movements: movements,
              ),
            )..add(const MovementsStarted()),
          ),
          BlocProvider<WeatherBloc>(
            create: (_) =>
                WeatherBloc(repository: const DemoWeatherRepository()),
          ),
        ],
        child: const MaterialApp(home: DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('PR19 · los filtros cambian las gráficas sin desbordar', (
    tester,
  ) async {
    await pumpDashboard(tester, sampleMovements);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Egresos'));
    await tester.pumpAndSettle();

    final chart = tester.widget<BarChart>(find.byType(BarChart)).data;
    expect(chart.minY, lessThan(0));
    expect(
      chart.barGroups.map((group) => group.barRods.single.toY),
      <double>[-200, -300],
    );
    expect(find.byType(PieChart), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Ingresos'));
    await tester.pumpAndSettle();

    expect(find.byType(PieChart), findsNothing);
    expect(
      find.text('Sin gastos para el filtro seleccionado.'),
      findsOneWidget,
    );
  });

  testWidgets('PR19 · sin movimientos muestra el estado vacío de la página', (
    tester,
  ) async {
    await pumpDashboard(tester, const <Movement>[]);

    expect(
      find.text('Aún no hay movimientos para el filtro seleccionado.'),
      findsOneWidget,
    );
    expect(find.byType(BarChart), findsNothing);
  });
}
