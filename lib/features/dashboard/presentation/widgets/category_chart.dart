import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica circular de gastos por categoría, con leyenda.
///
/// Recibe los totales ya agrupados y ordenados. Aquí solo se obtiene la
/// proporción que ocupa cada sección, que es un dato de presentación.
class CategoryChart extends StatelessWidget {
  const CategoryChart({super.key, required this.data});

  final List<CategoryTotal> data;

  /// Por debajo de esta proporción el rótulo no cabe dentro de la sección; el
  /// porcentaje se lee en la leyenda.
  static const double _minShareForTitle = 0.08;

  static const List<Color> _lightPalette = <Color>[
    Color(0xFF257DE0),
    Color(0xFFF47230),
    Color(0xFF00B894),
    Color(0xFFF2A600),
    Color(0xFFEE7FAC),
    Color(0xFF008A17),
    Color(0xFF6A4CE2),
    Color(0xFFEC4647),
  ];

  static const List<Color> _darkPalette = <Color>[
    Color(0xFF338CED),
    Color(0xFFE76624),
    Color(0xFF00A888),
    Color(0xFFD28E05),
    Color(0xFFE24D8B),
    Color(0xFF0AAC23),
    Color(0xFF9887EF),
    Color(0xFFEB6263),
  ];

  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(0, (sum, item) => sum + item.amount);
    if (total <= 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Sin gastos para el filtro seleccionado.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            key: const ValueKey('category-chart'),
            PieChartData(
              centerSpaceRadius: 38,
              sectionsSpace: 2,
              startDegreeOffset: -90,
              sections: [
                for (final (index, item) in data.indexed)
                  _section(theme, index, item.amount, item.amount / total),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final (index, item) in data.indexed)
          _LegendItem(
            color: _colorAt(theme, index),
            category: item.category,
            detail:
                '${MoneyFormat.soles(item.amount)} · '
                '${(item.amount / total * 100).toStringAsFixed(1)} %',
          ),
      ],
    );
  }

  PieChartSectionData _section(
    ThemeData theme,
    int index,
    double amount,
    double share,
  ) {
    final color = _colorAt(theme, index);
    final isDark =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    return PieChartSectionData(
      value: amount,
      color: color,
      radius: 48,
      showTitle: share >= _minShareForTitle,
      title: '${(share * 100).toStringAsFixed(0)} %',
      titleStyle: theme.textTheme.labelMedium?.copyWith(
        color: isDark ? Colors.white : Colors.black,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  /// Los colores no se repiten: a partir de la novena categoría se usa un tono
  /// neutro y la leyenda identifica la sección.
  static Color _colorAt(ThemeData theme, int index) {
    final palette = theme.brightness == Brightness.dark
        ? _darkPalette
        : _lightPalette;
    return index < palette.length ? palette[index] : theme.colorScheme.outline;
  }
}

/// Fila de la leyenda. El texto va en dos líneas para que un nombre largo no
/// desborde en pantallas de 320 dp.
class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.category,
    required this.detail,
  });

  final Color color;
  final String category;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category, style: textTheme.bodyMedium),
                Text(detail, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
