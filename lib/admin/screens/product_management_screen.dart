import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/shop_sync.dart';
import '../utils/dashboard_stats.dart';
import '../widgets/product_form.dart';
import '../widgets/product_row.dart';
import '../widgets/dashboard_card.dart';

class ProductManagementScreen extends StatefulWidget {
  final ShopSync sync;
  const ProductManagementScreen(this.sync, {super.key});
  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  String query = '';
  String? category, region, availability;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  ShopSync get sync => widget.sync;

  void edit([Product? product]) {
    showDialog<void>(
      useRootNavigator: false,
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductForm(sync, product),
    );
  }

  Future<void> remove(Product product) async {
    final confirmed = await showDialog<bool>(
      useRootNavigator: false,
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce produit ?'),
        content: Text(product.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await sync.change('DELETE', '/products/${product.id}');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Produit supprimé.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Suppression impossible. Vérifiez la connexion et la disponibilité du produit.',
            ),
          ),
        );
      }
    }
  }

  Widget filter(
    String label,
    List<String> options,
    String? value,
    ValueChanged<String?> change,
  ) => SizedBox(
    width: 174,
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('Tous')),
        for (final v in options) DropdownMenuItem(value: v, child: Text(v)),
      ],
      onChanged: (v) => setState(() => change(v)),
    ),
  );

  List<Product> get filteredProducts {
    final matches = <Product>[];
    for (final product in sync.products) {
      final text =
          '${product.title} ${product.titleAr} ${product.region} ${product.category}';
      if (!text.toLowerCase().contains(query)) continue;
      if (category != null && product.category != category) continue;
      if (region != null && product.region != region) continue;
      if (availability != null && stockStatus(product) != availability) {
        continue;
      }
      matches.add(product);
    }
    return matches;
  }

  void clearFilters() {
    setState(() {
      search.clear();
      query = '';
      category = null;
      region = null;
      availability = null;
    });
  }

  Widget filters() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        filter(
          'Catégorie',
          productCategories,
          category,
          (value) => category = value,
        ),
        filter('Région', productRegions, region, (value) => region = value),
        for (final label in stockLabels)
          ChoiceChip(
            label: Text(label),
            selected: availability == label,
            onSelected: (selected) {
              setState(() => availability = selected ? label : null);
            },
          ),
        TextButton(onPressed: clearFilters, child: const Text('Réinitialiser')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredProducts;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        DashboardCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      items.length == 1
                          ? '1 produit'
                          : '${items.length} produits',
                      style: heading,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => edit(),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un produit'),
                  ),
                ],
              ),
              TextField(
                controller: search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText:
                      'Rechercher un produit, une catégorie ou une région',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) =>
                    setState(() => query = v.trim().toLowerCase()),
              ),

              filters(),
              if (items.isEmpty) const Text('Aucun produit à afficher.'),
              for (final product in items) ...[
                const Divider(),
                ProductRow(
                  product: product,
                  onEdit: () => edit(product),
                  onDelete: () => remove(product),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
