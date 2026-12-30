import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/http_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';

/// Pruebas propias del Hito 4a: fallos que la aceptación no cubre.
void main() {
  HttpWeatherRepository repositoryWith(MockClientHandler handler) {
    final repository = HttpWeatherRepository(client: MockClient(handler));
    addTearDown(repository.close);
    return repository;
  }

  group('PR9 · HttpWeatherRepository', () {
    test('un campo numérico que llega como texto es un formato inválido',
        () async {
      final repository = repositoryWith(
        (request) async => http.Response(
          '{"current": {"temperature_2m": "17.4", '
          '"wind_speed_10m": 9.6, "weather_code": 2}}',
          200,
        ),
      );

      await expectLater(
        repository.fetchCurrent(),
        throwsA(isA<WeatherFormatException>()),
      );
    });

    test('un 401 conserva el código y no expone el cuerpo', () async {
      final repository = repositoryWith(
        (request) async => http.Response('detalle interno', 401),
      );

      await expectLater(
        repository.fetchCurrent(),
        throwsA(
          isA<WeatherHttpException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                (error) => error.message,
                'message',
                isNot(contains('detalle interno')),
              ),
        ),
      );
    });

    test('un SocketException directo es un fallo de red', () async {
      final repository = repositoryWith(
        (request) async => throw const SocketException('sin red'),
      );

      await expectLater(
        repository.fetchCurrent(),
        throwsA(isA<WeatherNetworkException>()),
      );
    });
  });
}
