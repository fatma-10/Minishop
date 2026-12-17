import '../../data/catalogue.dart' as seed;
import '../../models/product.dart';
import '../../utils/catalog_utils.dart';
import '../models/category_stats.dart';

const lowLimit = 5;
// Keep every original choice available even after a product is deleted.
final productCategories = categories(seed.products);
final productRegions = originalRegions();
final productPhotos = [for (final product in seed.products) product.photo];
const stockLabels = ['Disponible', 'Stock faible', 'En rupture'];

List<String> originalRegions() {
  final regions = <String>[];
  for (final product in seed.products) {
    if (!regions.contains(product.region)) regions.add(product.region);
  }
  return regions;
}

int stockGroup(Product product) {
  if (!product.inStock) return 2;
  if (product.stock <= lowLimit) return 1;
  return 0;
}

String stockStatus(Product product) => stockLabels[stockGroup(product)];

// Count each product once, even if it has many units.
List<int> stockCounts(List<Product> products) {
  final counts = [0, 0, 0];
  for (final product in products) {
    final index = stockGroup(product);
    counts[index]++;
  }
  return counts;
}

double inventoryValue(List<Product> products) {
  double total = 0;
  for (final product in products) {
    total += product.price * product.stock;
  }
  return total;
}

int totalStock(List<Product> items) {
  int total = 0;
  for (final product in items) {
    total += product.stock;
  }
  return total;
}

List<CategoryStats> categoryStats(List<Product> items) {
  final result = <CategoryStats>[];
  for (final name in productCategories) {
    final group = byCategory(items, name);
    result.add(CategoryStats(name, group.length, totalStock(group)));
  }
  return result;
}

List<Product> lowestStockFirst(List<Product> products) {
  final sorted = List<Product>.of(products);
  sorted.sort((a, b) => a.stock.compareTo(b.stock));
  return sorted;
}

List<Product> productsToRestock(List<Product> products) {
  final result = <Product>[];
  for (final product in products) {
    if (product.stock <= lowLimit) result.add(product);
  }
  return lowestStockFirst(result);
}

Map<String, int> stockByRegion(List<Product> products) {
  // A region with no products should still appear on the chart.
  final totals = <String, int>{};
  for (final region in productRegions) {
    int units = 0;
    for (final product in products) {
      if (product.region == region) units += product.stock;
    }
    totals[region] = units;
  }
  return totals;
}

List<MapEntry<String, int>> topProducts(
  List<Product> products,
  Map<String, int> counts,
) {
  final result = <MapEntry<String, int>>[];
  for (final product in products) {
    final count = counts[product.id.toString()];
    if (count != null && count > 0) result.add(MapEntry(product.title, count));
  }
  result.sort((first, second) => second.value.compareTo(first.value));
  // Include all products tied with the fifth so a tie is never split.
  if (result.length <= 5) return result;
  final limit = result[4].value;
  return [
    for (final entry in result)
      if (entry.value >= limit) entry,
  ];
}
