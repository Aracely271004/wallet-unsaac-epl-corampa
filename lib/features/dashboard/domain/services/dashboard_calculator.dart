import 'package:wallet_unsaac/core/utils/date_format.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Cálculos del panel financiero.
///
/// Es una clase pura: no conoce Flutter, Firestore ni el bloc. Recibe la lista
/// de movimientos y un filtro, y devuelve un [DashboardData] listo para pintar.
/// Al ser pura se puede probar con casos límite sin levantar widgets.
abstract final class DashboardCalculator {
  /// Calcula los indicadores del panel.
  ///
  /// Reglas:
  /// - aplicar [DashboardFilter.type] y el rango inclusivo `from`–`to` por día;
  /// - sumar ingresos y egresos del conjunto filtrado;
  /// - `expensesByCategory`: solo egresos, agrupados por categoría, ordenados
  ///   de mayor a menor monto (desempate alfabético);
  /// - `monthlyBalance`: suma de `signedAmount` agrupada por año-mes, ordenada
  ///   ascendentemente;
  /// - si no hay movimientos que cumplan el filtro, devolver
  ///   `DashboardData.empty()`;
  /// - si `from` es posterior a `to`, devolver vacío.
  ///
  /// Recorre la lista una sola vez. Los importes no se redondean aquí: el
  /// redondeo a dos decimales es de presentación (`MoneyFormat`).
  static DashboardData calculate(
    List<Movement> movements, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    final from = _dayOrNull(filter.from);
    final to = _dayOrNull(filter.to);
    if (from != null && to != null && from.isAfter(to)) {
      return const DashboardData.empty();
    }

    var income = 0.0;
    var expenses = 0.0;
    var count = 0;
    final byCategory = <String, double>{};
    final byMonth = <(int, int), double>{};

    for (final movement in movements) {
      if (filter.type != null && movement.type != filter.type) continue;
      // Se compara por día: un movimiento de las 15:00 pertenece al último día
      // del rango aunque `to` sea medianoche.
      final day = dateOnly(movement.date);
      if (from != null && day.isBefore(from)) continue;
      if (to != null && day.isAfter(to)) continue;

      count += 1;
      if (movement.isIncome) {
        income += movement.amount;
      } else {
        expenses += movement.amount;
        byCategory[movement.category] =
            (byCategory[movement.category] ?? 0) + movement.amount;
      }
      final month = (day.year, day.month);
      byMonth[month] = (byMonth[month] ?? 0) + movement.signedAmount;
    }
    if (count == 0) return const DashboardData.empty();

    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      count: count,
      expensesByCategory: _sortedCategories(byCategory),
      monthlyBalance: _sortedMonths(byMonth),
    );
  }

  static DateTime? _dayOrNull(DateTime? value) =>
      value == null ? null : dateOnly(value);

  static List<CategoryTotal> _sortedCategories(Map<String, double> totals) =>
      <CategoryTotal>[
        for (final MapEntry(:key, :value) in totals.entries)
          CategoryTotal(category: key, amount: value),
      ]..sort((a, b) {
        final byAmount = b.amount.compareTo(a.amount);
        return byAmount != 0 ? byAmount : a.category.compareTo(b.category);
      });

  static List<MonthlyBalance> _sortedMonths(Map<(int, int), double> totals) =>
      <MonthlyBalance>[
        for (final MapEntry(key: (year, month), :value) in totals.entries)
          MonthlyBalance(year: year, month: month, balance: value),
      ]..sort((a, b) {
        final byYear = a.year.compareTo(b.year);
        return byYear != 0 ? byYear : a.month.compareTo(b.month);
      });
}
