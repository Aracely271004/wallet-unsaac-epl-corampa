import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import '../support/test_data.dart';

void main() {
  testWidgets('PR10 · «Reintentar» recupera la tarjeta después de un fallo', (
    tester,
  ) async {
    final repository = _OfflineOnceWeatherRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<WeatherBloc>(
            create: (_) => WeatherBloc(repository: repository)
              ..add(const WeatherLoadRequested()),
            child: const WeatherCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clima no disponible'), findsOneWidget);
    expect(find.text(const WeatherNetworkException().message), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Cusco · 17.4 °C'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
    expect(repository.calls, 2);
  });
}

/// Falla en la primera consulta y responde en las siguientes.
class _OfflineOnceWeatherRepository implements WeatherRepository {
  int calls = 0;

  @override
  Future<WeatherSnapshot> fetchCurrent() async {
    calls += 1;
    if (calls == 1) throw const WeatherNetworkException();
    return sampleWeather;
  }
}
