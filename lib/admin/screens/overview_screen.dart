import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../widgets/product_image.dart';
import '../data/activity_tracker.dart';
import '../utils/dashboard_stats.dart';
import '../widgets/category_chart.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/dashboard_layout.dart';
import '../widgets/kpi_card.dart';
import '../widgets/stock_chart.dart';

class OverviewScreen extends StatelessWidget {
  final List<Product> products;
  final ActivityTracker activity;
  const OverviewScreen({
    super.key,
    required this.products,
    required this.activity,
  });

  Widget attention() {
    final items = productsToRestock(products);
    return panel('À réapprovisionner', [
      if (products.isEmpty)
        const Text('Le catalogue est vide.')
      else if (items.isEmpty)
        const Text('Chaque produit dispose d’au moins 6 unités.'),
      for (final product in items.take(3))
        Row(
          spacing: 10,
          children: [
            SizedBox.square(
              dimension: 44,
              child: ProductImage(product: product),
            ),
            Expanded(
              child: Text(
                product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            stockBadge(product),
          ],
        ),
      if (items.length > 3)
        Text(
          'Consultez les ${items.length} produits dans « Gestion du stock ».',
          style: const TextStyle(color: muted),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final counts = stockCounts(products);
    final amount = inventoryValue(products)
        .toStringAsFixed(2)
        .replaceAll('.', ',');
    return dashboardColumn([
      kpiCards([
        KpiCard(
          Icons.sell_outlined,
          'Nombre total de produits',
          products.length,
        ),
        KpiCard(
          Icons.inventory_2_outlined,
          'Stock total en unités',
          totalStock(products),
          color: blue,
        ),
        KpiCard(
          Icons.remove_shopping_cart_outlined,
          'Produits en rupture de stock',
          counts[2],
          color: coral,
        ),
        KpiCard(
          Icons.warning_amber_rounded,
          'Produits à stock faible',
          counts[1],
          color: amber,
        ),
        Tooltip(
          message:
              'Somme des prix unitaires multipliés par les quantités en stock',
          child: KpiCard(
            Icons.account_balance_wallet_outlined,
            'Valeur estimée du stock',
            '$amount DT',
            highlight: true,
            color: const Color(0xFF82E5D1),
          ),
        ),
      ]),
      dashboardPair(StockChart(counts), CategoryChart(categoryStats(products))),
      dashboardPair(
        bars(
          'Activité cumulée',
          {
            'Consultations de produits': activity.views,
            'Ajouts aux favoris': activity.favoritesAdded,
            'Ajouts aux coffrets': activity.productsAdded,
            'Envois simulés de coffrets': activity.boxesSubmitted,
          }.entries,
          color: violet,
          unit: 'actions',
        ),
        attention(),
      ),
    ]);
  }
}
