import '../models/product.dart';
 
// Garde seulement les produits de la catégorie demandée
List<Product> byCategory(List<Product> products, String category) {
  List<Product> resultat = [];
  for (final p in products) {
    if (p.category == category) {
      resultat.add(p);
    }
  }
  return resultat;
}
 
// Additionne les prix, puis divise par le nombre de produits
double averagePrice(List<Product> products) {
  if (products.isEmpty) return 0;
  double total = 0;
  for (final p in products) {
    total += p.price;
  }
  return total / products.length;
}

Product? cheapest(List<Product> products){
  if(products.isEmpty) return null;
  Product result = products[0];
  for (final p in products) {
    if (p.price < result.price) {
      result = p;
    }
  }
  return result;
}

List<String> categories(List<Product> products){
  List<String> result = [];
  for (final p in products) {
    if (!result.contains(p.category)) {
      result.add(p.category);
    }
  }
  return result;
}