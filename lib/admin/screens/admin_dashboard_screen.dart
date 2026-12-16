import 'package:flutter/material.dart';

import '../../data/products_data.dart';
import '../../utils/catalog_utils.dart';
import '../../widgets/product_image.dart';
import '../data/activity_tracker.dart';
import '../utils/dashboard_stats.dart';
import '../widgets/category_chart.dart';
import '../widgets/dashboard_card.dart';

class AdminDashboardScreen extends StatelessWidget {
  final ActivityTracker activity;
  const AdminDashboardScreen({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final available = products.where((p) => p.inStock).length;
    final rating = averageRating(products);

    return Theme(
      data: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: mint,
      ),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: mint,
          foregroundColor: teal,
          centerTitle: false,
          titleSpacing: 0,
          title: const Text(
            'MiniShop Admin',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              const Text(
                'Dashboard overview',
                style: TextStyle(
                  fontSize: 26,
                  letterSpacing: -.7,
                  color: ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              pair(
                KpiCard(
                  Icons.shopping_bag_outlined,
                  'Total products',
                  products.length,
                ),
                KpiCard(
                  Icons.inventory_2_outlined,
                  'Total stock',
                  totalStock(products),
                  color: const Color(0xFF35789B),
                ),
              ),
              const SizedBox(height: 12),
              pair(
                KpiCard(
                  Icons.check_circle_outline,
                  'Available products',
                  available,
                  color: const Color(0xFF328558),
                ),
                KpiCard(
                  Icons.remove_shopping_cart_outlined,
                  'Out of stock',
                  products.length - available,
                  color: coral,
                ),
              ),
              const SizedBox(height: 22),
              const Text('Catalogue analytics', style: heading),
              const SizedBox(height: 12),
              DashboardCard(
                child: pair(
                  average(
                    Icons.sell_outlined,
                    teal,
                    'Average price',
                    products.isEmpty
                        ? '—'
                        : '${averagePrice(products).toStringAsFixed(2)} DT',
                  ),
                  average(
                    Icons.star_rounded,
                    const Color(0xFFEAA32A),
                    'Average rating',
                    rating == null ? '—' : '${rating.toStringAsFixed(2)} / 5',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CategoryChart(categoryStats(products)),
              const SizedBox(height: 16),
              const LowStockList(),
              const SizedBox(height: 16),
              ActivitySummary(activity),
            ],
          ),
        ),
      ),
    );
  }

  Widget pair(Widget left, Widget right) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget average(IconData icon, Color color, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: muted)),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 5),
            Flexible(child: Text(value, style: heading)),
          ],
        ),
      ],
    );
  }
}

class LowStockList extends StatelessWidget {
  const LowStockList({super.key});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Low stock products', style: heading),
          if (products.isEmpty) const Text('No products yet.'),
          for (final product in lowestStock(products))
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 46,
                    child: ProductImage(product: product),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        Text(
                          product.category,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: product.inStock ? mint : const Color(0xFFFDEBEA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${product.stock} left',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: product.inStock ? teal : coral,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ActivitySummary extends StatelessWidget {
  final ActivityTracker activity;
  const ActivitySummary(this.activity, {super.key});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Activity this session', style: heading),
          const SizedBox(height: 5),
          const Text(
            'Counters reset when the app restarts.',
            style: TextStyle(color: muted, fontSize: 13),
          ),
          entry(
            Icons.add_box_outlined,
            'Products added to gift box',
            activity.productsAdded,
          ),
          entry(
            Icons.indeterminate_check_box_outlined,
            'Products removed from gift box',
            activity.productsRemoved,
          ),
          entry(
            Icons.favorite_outline,
            'Favorites added',
            activity.favoritesAdded,
          ),
          entry(
            Icons.heart_broken_outlined,
            'Favorites removed',
            activity.favoritesRemoved,
          ),
          entry(
            Icons.card_giftcard,
            'Gift boxes submitted',
            activity.boxesSubmitted,
          ),
        ],
      ),
    );
  }

  Widget entry(IconData icon, String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          Icon(icon, color: teal, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Text('$count', style: heading),
        ],
      ),
    );
  }
}
