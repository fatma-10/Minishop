import 'package:flutter/material.dart';
import 'package:minishop/models/product.dart';

import 'favorite_button.dart';
import 'product_image.dart';
import 'rating_stars.dart';

class ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final String? title;
  final String? region;
  final bool isFavorite;
  final VoidCallback? onFavorite;
  final VoidCallback? onAdd;
  final String? addLabel;
  final String? stockLabel;
  final double starSize;

  const ProductTile({
    super.key,
    required this.product,
    required this.onTap,
    this.title,
    this.region,
    this.isFavorite = false,
    this.onFavorite,
    this.onAdd,
    this.addLabel,
    this.stockLabel,
    this.starSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    ProductImage(product: product),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: onFavorite == null
                          ? const FavoriteButton()
                          : IconButton.filledTonal(
                              onPressed: onFavorite,
                              icon: Icon(
                                isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: isFavorite
                                    ? const Color(0xFFE4626A)
                                    : Colors.grey,
                                size: 18,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.all(7),
                                minimumSize: const Size(32, 32),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title ?? product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (region != null) ...[
                const SizedBox(height: 2),
                Text(
                  region!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF628089),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      product.formattedPrice,
                      style: const TextStyle(
                        color: Color(0xFF1AA59F),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  RatingStars(rating: product.rating, size: starSize),
                ],
              ),
              if (onAdd != null)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onAdd,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1AA59F),
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(addLabel ?? 'Ajouter'),
                  ),
                )
              else if (stockLabel != null)
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    stockLabel!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFE4626A),
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
