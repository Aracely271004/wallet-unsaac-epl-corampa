import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/dashboard/domain/services/dashboard_calculator.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

import '../support/test_data.dart';

/// Pruebas propias del Hito 4b: casos que la aceptación no cubre.
void main() {
  group('DashboardCalculator', () {
    test('PR11 · el último día del rango incluye movimientos con hora', () {
      final lastDayAfternoon = foodNovember.copyWith(
        id: 'tarde',
        date: DateTime(2026, 11, 20, 15),
      );
      final nextDay = transportNovember.copyWith(
        id: 'dia-siguiente',
        date: DateTime(2026, 11, 21),
      );

      final data = DashboardCalculator.calculate(
        <Movement>[lastDayAfternoon, nextDay],
        filter: DashboardFilter(
          from: DateTime(2026, 11, 20),
          to: DateTime(2026, 11, 20),
        ),
      );

      expect(data.count, 1);
      expect(data.expenses, lastDayAfternoon.amount);
    });

    test('PR11 · un mes solo de egresos tiene saldo negativo en la serie', () {
      final data = DashboardCalculator.calculate(<Movement>[
        incomeNovember,
        foodOctober,
      ]);

      expect(data.monthlyBalance, const <MonthlyBalance>[
        MonthlyBalance(year: 2026, month: 10, balance: -200),
        MonthlyBalance(year: 2026, month: 11, balance: 1000),
      ]);
    });
  });
}
