import 'package:flutter/material.dart';
import 'package:minishop/models/product.dart';

import '../data/products_data.dart';
import '../recommendation/recommender.dart';
import '../widgets/favorite_button.dart';
import '../widgets/product_image.dart';
import '../widgets/rating_stars.dart';
import '../widgets/recommendation_card.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;
  final bool isArabic;
  final VoidCallback? onAddToBox;
  final bool isFavorite;
  final VoidCallback? onFavorite;
  final List<Recommendation> similar;
  final void Function(Product)? onOpenProduct;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.isArabic = false,
    this.onAddToBox,
    this.isFavorite = false,
    this.onFavorite,
    this.similar = const [],
    this.onOpenProduct,
  });

  String label(String french, String arabic) => isArabic ? arabic : french;

  @override
  Widget build(BuildContext context) {
    final title = isArabic ? product.titleAr : product.title;
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            FavoriteButton(initiallyLiked: isFavorite, onToggle: onFavorite),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(height: 250, child: ProductImage(product: product)),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              product.formattedPrice,
              style: const TextStyle(
                fontSize: 20,
                color: Color(0xFF1AA59F),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            RatingStars(rating: product.rating),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Chip(
                avatar: Icon(
                  product.inStock ? Icons.check_circle : Icons.cancel,
                  color: product.inStock ? Colors.green : Colors.red,
                ),
                label: Text(
                  product.inStock
                      ? label('En stock', 'متوفر')
                      : label('Rupture de stock', 'نفد المخزون'),
                ),
                backgroundColor: product.inStock
                    ? Colors.green[50]
                    : Colors.red[50],
              ),
            ),
            const SizedBox(height: 8),
            Text(product.description, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Text('${label('Producteur', 'المنتج')} · ${product.producer}'),
            Text(
              '${label('Région', 'الجهة')} · ${isArabic ? arabicRegions[product.region] : product.region}',
            ),
            Text('${label('Saison', 'الموسم')} · ${product.season}'),
            if (similar.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                label('Produits similaires', 'منتجات مشابهة'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 160,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final r in similar)
                      RecommendationCard(
                        recommendation: r,
                        isArabic: isArabic,
                        onTap: () => onOpenProduct?.call(r.product),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              icon: const Icon(Icons.add_shopping_cart),
              label: Text(label('Ajouter au coffret', 'أضف إلى الصندوق')),
              onPressed: product.inStock
                  ? () {
                      if (onAddToBox != null) {
                        Navigator.pop(context);
                        onAddToBox!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${product.title} ${label('ajouté au coffret', 'أُضيف إلى الصندوق')}',
                            ),
                          ),
                        );
                      }
                    }
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
