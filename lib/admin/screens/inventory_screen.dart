import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../utils/dashboard_stats.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/dashboard_layout.dart';
import '../widgets/category_chart.dart';
import '../widgets/stock_chart.dart';

class InventoryScreen extends StatelessWidget {
  final List<Product> products;
  const InventoryScreen({super.key, required this.products});

  Widget distribution() {
    final counts = stockCounts(products);
    return panel('Disponibilité du catalogue', [
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Row(
          children: [
            for (int i = 0; i < counts.length; i++)
              if (counts[i] > 0)
                Expanded(
                  flex: counts[i],
                  child: Tooltip(
                    message: '${stockLabels[i]} · ${counts[i]}',
                    child: Container(height: 18, color: colors[i]),
                  ),
                ),
          ],
        ),
      ),
      Wrap(
        spacing: 24,
        runSpacing: 8,
        children: [
          for (int i = 0; i < counts.length; i++)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(Icons.circle, size: 10, color: colors[i]),
                Text(
                  '${stockLabels[i]} · ${counts[i]}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
        ],
      ),
    ]);
  }

  Widget lowest() {
    final alerts = productsToRestock(products);
    final needsStock = alerts.isNotEmpty;
    final items = needsStock ? alerts : lowestStockFirst(products);
    final scale = needsStock ? lowLimit + 1 : items.last.stock;
    final displayed = needsStock ? items : items.take(5);
    return panel('Stocks les plus bas', [
      Text(
        needsStock
            ? 'Les barres indiquent le stock restant par rapport au seuil de 6 unités.'
            : 'Tous les stocks dépassent 5 unités. Voici les plus bas.',
        style: const TextStyle(color: muted, fontSize: 13),
      ),
      for (final item in displayed)
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(item.title),
                  Tooltip(
                    message: '${item.stock} sur $scale unités',
                    child: LinearProgressIndicator(
                      value: item.stock / scale,
                      semanticsLabel:
                          '${item.title} · ${item.stock} sur $scale',
                      minHeight: 8,
                      color: colors[stockGroup(item)],
                      backgroundColor: const Color(0xFFEAEFF2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            stockBadge(item),
          ],
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const DashboardCard(
        child: Text('Ajoutez un produit pour suivre le stock.'),
      );
    }
    return dashboardColumn([
      distribution(),
      dashboardPair(
        lowest(),
        CategoryChart(categoryStats(products), showStock: true),
      ),
      bars(
        'Stock par région',
        stockByRegion(products).entries,
        note: 'Unités classées selon la région d’origine du produit.',
      ),
    ]);
  }
}
