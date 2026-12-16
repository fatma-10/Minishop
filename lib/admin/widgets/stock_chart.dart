import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../utils/dashboard_stats.dart';
import 'dashboard_card.dart';

const colors = [teal, amber, coral];

Widget stockBadge(Product product) {
  final label = stockStatus(product);
  final color = colors[stockGroup(product)];
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      '$label · ${product.stock}',
      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: color),
    ),
  );
}

class StockChart extends StatelessWidget {
  final List<int> counts;
  const StockChart(this.counts, {super.key});
  @override
  Widget build(BuildContext context) {
    final total = counts[0] + counts[1] + counts[2];
    if (total == 0) {
      return const DashboardCard(
        child: Text(
          'Catalogue vide. La répartition des stocks apparaîtra ici.',
        ),
      );
    }
    const labels = [
      'Disponible (6 et plus)',
      'Stock faible (1 à 5)',
      'En rupture (0)',
    ];
    final donut = SizedBox.square(
      dimension: 164,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              centerSpaceRadius: 56,
              sectionsSpace: 2,
              pieTouchData: PieTouchData(enabled: false),
              sections: [
                for (int i = 0; i < counts.length; i++)
                  if (counts[i] > 0)
                    PieChartSectionData(
                      value: counts[i].toDouble(),
                      radius: 24,
                      color: colors[i],
                      showTitle: false,
                    ),
              ],
            ),
            duration: Duration.zero,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$total',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 28,
                  color: ink,
                ),
              ),
              Text(
                total == 1 ? 'produit' : 'produits',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        for (int i = 0; i < counts.length; i++)
          Row(
            spacing: 8,
            children: [
              Icon(Icons.circle, size: 10, color: colors[i]),
              Expanded(
                child: Tooltip(
                  message: "${counts[i]} sur $total",
                  child: Text(labels[i]),
                ),
              ),
              Text(
                '${counts[i]}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
      ],
    );
    // Choose the arrangement before the enclosing row measures its height.
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Disponibilité des produits', style: heading),
          const SizedBox(height: 20),
          if (MediaQuery.sizeOf(context).width >= 1140)
            Row(
              spacing: 18,
              children: [
                donut,
                Expanded(child: legend),
              ],
            )
          else
            Column(spacing: 16, children: [donut, legend]),
        ],
      ),
    );
  }
}
