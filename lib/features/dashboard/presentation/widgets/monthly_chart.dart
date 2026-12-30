import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica de barras del saldo mensual.
///
/// Recibe la serie ya calculada y ordenada. Los saldos positivos suben desde el
/// eje cero y los negativos bajan; el valor exacto se lee al tocar una barra.
class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.data});

  final List<MonthlyBalance> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Sin movimientos para el periodo seleccionado.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Semantics(
      label: data
          .map((item) => '${item.label}: ${MoneyFormat.soles(item.balance)}')
          .join(', '),
      child: SizedBox(
        height: 220,
        child: LayoutBuilder(
          builder: (context, constraints) =>
              _buildChart(context, constraints.maxWidth),
        ),
      ),
    );
  }

  Widget _buildChart(BuildContext context, double width) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final positive = isDark ? const Color(0xFF338CED) : const Color(0xFF257DE0);
    final negative = isDark ? const Color(0xFFEB6263) : const Color(0xFFEC4647);

    // Los espacios reservados crecen con el tamaño de letra del sistema.
    final textScale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final leftSize = 54 * textScale;
    final slotWidth = math.max(1.0, (width - leftSize) / data.length);
    // Con muchos meses se rotula uno de cada `labelStep`, contando desde el más
    // reciente, para que las etiquetas no se solapen.
    final labelStep = (46 * textScale / slotWidth).ceil();
    final axis = _AxisRange.of(data);

    return BarChart(
      key: const ValueKey('monthly-chart'),
      BarChartData(
        minY: axis.min,
        maxY: axis.max,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: axis.step,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(y: 0, color: scheme.outline, strokeWidth: 1),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: leftSize,
              interval: axis.step,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(
                  _axisLabel(value),
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30 * textScale,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if ((data.length - 1 - index) % labelStep != 0) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    data[index].label,
                    style: theme.textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => scheme.inverseSurface,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final item = data[group.x];
              return BarTooltipItem(
                '${item.label}\n${MoneyFormat.soles(item.balance)}',
                TextStyle(
                  color: scheme.onInverseSurface,
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
        ),
        barGroups: [
          for (final (index, item) in data.indexed)
            BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: item.balance,
                  width: math.min(28, slotWidth * 0.5),
                  color: item.balance < 0 ? negative : positive,
                  borderRadius: item.balance < 0
                      ? const BorderRadius.vertical(bottom: Radius.circular(4))
                      : const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// Rótulo breve del eje: `S/ 500`, `-S/ 1.5k`.
  static String _axisLabel(double value) {
    final sign = value < 0 ? '-' : '';
    final absolute = value.abs();
    if (absolute < 1000) return '${sign}S/ ${absolute.toStringAsFixed(0)}';
    final thousands = absolute / 1000;
    final decimals = thousands == thousands.roundToDouble() ? 0 : 1;
    return '${sign}S/ ${thousands.toStringAsFixed(decimals)}k';
  }
}

/// Límites del eje vertical. Siempre incluyen el cero y son múltiplos de un
/// paso «redondo» (1, 2 o 5 por una potencia de diez).
class _AxisRange {
  const _AxisRange({required this.min, required this.max, required this.step});

  factory _AxisRange.of(List<MonthlyBalance> data) {
    var lowest = 0.0;
    var highest = 0.0;
    for (final item in data) {
      lowest = math.min(lowest, item.balance);
      highest = math.max(highest, item.balance);
    }

    final step = _roundStep((highest - lowest) / 4);
    final min = (lowest / step).floor() * step;
    final max = (highest / step).ceil() * step;
    // Si todos los saldos son cero, se conserva un rango visible.
    return _AxisRange(min: min, max: max > min ? max : min + step, step: step);
  }

  final double min;
  final double max;
  final double step;

  static double _roundStep(double raw) {
    var magnitude = 1.0;
    while (magnitude * 10 <= raw) {
      magnitude *= 10;
    }
    for (final factor in const <double>[1, 2, 5]) {
      if (raw <= factor * magnitude) return factor * magnitude;
    }
    return 10 * magnitude;
  }
}
