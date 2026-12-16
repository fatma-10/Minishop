import 'package:flutter_test/flutter_test.dart';
import 'package:minishop/data/products_data.dart';
import 'package:minishop/recommendation/recommender.dart';

void main() {
  final recommender = Recommender(products);

  test('a product is most similar to itself', () {
    for (final p in products) {
      expect(recommender.similarity(p.id, p.id), closeTo(1, 1e-9));
      for (final o in products) {
        expect(recommender.similarity(p.id, o.id), lessThanOrEqualTo(1 + 1e-9));
      }
    }
  });

  test('similarity is symmetric', () {
    for (final a in products) {
      for (final b in products) {
        expect(
          recommender.similarity(a.id, b.id),
          closeTo(recommender.similarity(b.id, a.id), 1e-9),
        );
      }
    }
  });

  test('similar products exclude the product itself and out-of-stock ones', () {
    for (final p in products) {
      final similar = recommender.similarTo(p);
      expect(similar.any((r) => r.product.id == p.id), isFalse);
      expect(similar.every((r) => r.product.inStock), isTrue);
    }
  });

  test('cold start falls back to the best rated products', () {
    final recs = recommender.recommendFor();
    expect(recs, isNotEmpty);
    expect(recs.every((r) => r.because == null), isTrue);
  });

  test('recommendations skip what the user already has and explain why', () {
    final recs = recommender.recommendFor(favorites: {2}, purchased: [1]);
    expect(recs.any((r) => r.product.id == 1 || r.product.id == 2), isFalse);
    expect(recs.first.because, isNotNull);
  });

  test('shared keywords link products across categories', () {
    // Olive oil (Huiles) and olive oil soap (Artisanat) share "huile olive".
    final oil = products.firstWhere((p) => p.id == 1);
    final top = recommender.similarTo(oil, k: 1).first;
    expect(top.product.id, 7);
    expect(top.trait, SharedTrait.keyword);
  });

  test('a stronger signal outweighs a weaker one', () {
    // Bought the harissa (strong) but only viewed the dates (weak):
    // the top pick should come from the harissa side.
    final recs = recommender.recommendFor(purchased: [2], viewed: [3]);
    expect(recs.first.because?.id, 2);
  });
}
