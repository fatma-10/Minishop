import 'package:flutter/material.dart';

import '../models/category_stats.dart';
import 'dashboard_card.dart';
import 'dashboard_layout.dart';

class CategoryChart extends StatelessWidget {
  final List<CategoryStats> groups;
  final bool showStock;
  const CategoryChart(this.groups, {super.key, this.showStock = false});

  int value(CategoryStats group) {
    if (showStock) return group.stock;
    return group.productCount;
  }

  @override
  Widget build(BuildContext context) {
    int maxValue = 0;
    int total = 0;
    for (final group in groups) {
      final count = value(group);
      if (count > maxValue) maxValue = count;
      total += count;
    }
    return panel(showStock ? 'Stock par catégorie' : 'Produits par catégorie', [
      Text(
        showStock ? 'Unités en stock' : 'Nombre de produits au catalogue',
        style: const TextStyle(color: muted, fontSize: 13),
      ),
      if (total == 0)
        Text(showStock ? 'Aucune unité en stock.' : 'Le catalogue est vide.')
      else
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (int i = 0; i < groups.length; i++)
              Expanded(
                child: column(
                  groups[i],
                  categoryColors[i % categoryColors.length],
                  maxValue,
                  total,
                ),
              ),
          ],
        ),
    ]);
  }

  Widget column(CategoryStats group, Color color, int maxValue, int total) {
    final count = value(group);
    final percent = (100 * count / total).round();
    return Tooltip(
      message: '${group.name} · $count sur $total ($percent %)',
      child: Column(
        children: [
          SizedBox(
            height: 124,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 46,
                  height: 94 * count / maxValue,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              group.name,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
