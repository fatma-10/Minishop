import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../widgets/product_image.dart';
import 'dashboard_card.dart';
import 'stock_chart.dart';
import '../utils/dashboard_stats.dart';

class ProductRow extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const ProductRow({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Modifier',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, color: teal),
            ),
            IconButton(
              tooltip: 'Supprimer',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: coral),
            ),
          ],
        );
        final wide = constraints.maxWidth >= 640;
        final categoryIndex = productCategories.indexOf(product.category);
        return Column(
          children: [
            Row(
              spacing: 12,
              children: [
                SizedBox.square(
                  dimension: 54,
                  child: ProductImage(product: product),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 9,
                            color:
                                categoryColors[categoryIndex %
                                    categoryColors.length],
                          ),
                          Text(
                            product.category,
                            style: const TextStyle(color: muted),
                          ),
                          Text(
                            '· ${product.region}',
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ),
                      if (!wide)
                        Text(
                          product.formattedPrice,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                    ],
                  ),
                ),
                if (wide) ...[
                  SizedBox(
                    width: 115,
                    child: Text(
                      product.formattedPrice,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: stockBadge(product),
                    ),
                  ),
                  actions,
                ],
              ],
            ),
            if (!wide)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [stockBadge(product), actions],
              ),
          ],
        );
      },
    );
  }
}
