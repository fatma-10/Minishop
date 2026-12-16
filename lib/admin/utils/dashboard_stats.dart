import '../../models/product.dart';
import '../../utils/catalog_utils.dart';
import '../models/category_stats.dart';

int totalStock(List<Product> items) {
  int total = 0;
  for (final product in items) {
    total += product.stock;
  }
  return total;
}

double? averageRating(List<Product> items) {
  double total = 0;
  int count = 0;
  for (final product in items) {
    final rating = product.rating;
    if (rating != null) {
      total += rating;
      count++;
    }
  }
  return count == 0 ? null : total / count;
}

List<CategoryStats> categoryStats(List<Product> items) {
  final result = <CategoryStats>[];
  for (final name in categories(items)) {
    final group = byCategory(items, name);
    result.add(CategoryStats(name, group.length, totalStock(group)));
  }
  return result;
}

List<Product> lowestStock(List<Product> items) {
  // Sort a copy to preserve the shop's catalogue order.
  final sorted = List<Product>.of(items);
  sorted.sort((a, b) => a.stock.compareTo(b.stock));
  return sorted.take(3).toList();
}
