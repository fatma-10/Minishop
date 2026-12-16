import 'dart:math';

import '../models/product.dart';

/// Content-based recommender.
///
/// Every product becomes a sparse feature vector built from four blocks:
///   - category    (one-hot)
///   - region      (one-hot)
///   - price band  (one-hot: cheap / mid / premium, computed from the catalog)
///   - keywords    (TF-IDF over title + description)
/// Each block is normalised, multiplied by its weight, then the whole vector
/// is normalised, so the similarity of two products is their cosine
/// similarity (a plain dot product of unit vectors).
///
/// A user is represented the same way: the weighted average of the vectors of
/// the products they interacted with (viewed < favourite < in box < bought).
/// Recommendations are the unseen products closest to that profile.
///
/// Vectors are sparse maps, so adding products or features does not change
/// the code. For a very large catalog the neighbours would be precomputed
/// offline (or served by a nearest-neighbour index) behind the same API.
class Recommender {
  Recommender(this.catalog) {
    _build();
  }

  final List<Product> catalog;

  /// How much each block counts in the similarity.
  static const Map<String, double> blockWeights = {
    'cat': 1.0,
    'reg': 0.8,
    'kw': 0.7,
    'price': 0.4,
  };

  /// How strong each kind of interaction is.
  static const double viewWeight = 0.5;
  static const double favoriteWeight = 1.0;
  static const double boxWeight = 2.0;
  static const double purchaseWeight = 3.0;

  static const Set<String> _stopwords = {
    'avec', 'dans', 'pour', 'sans', 'après', 'puis', 'quand', 'leur',
    'leurs', 'sont', 'tout', 'toute', 'année', 'main', 'heures', 'petites',
    'semaines', 'trois', 'chaque', 'cette', 'entre', 'depuis', 'travail',
  };

  final Map<int, Product> _byId = {};
  final Map<int, Map<String, double>> _vectors = {};
  final Map<int, Set<String>> _keywords = {};
  final Map<int, int> _priceBand = {};
  double _meanRating = 0;

  // ---------------------------------------------------------------- building

  void _build() {
    for (final p in catalog) {
      _byId[p.id] = p;
      _keywords[p.id] = _tokens('${p.title} ${p.description}');
    }

    // Price bands: terciles of the catalog prices (0 = cheap, 2 = premium).
    for (final p in catalog) {
      final cheaper = catalog.where((o) => o.price < p.price).length;
      _priceBand[p.id] = cheaper * 3 ~/ catalog.length;
    }

    final rated = catalog.where((p) => p.rating != null);
    _meanRating = rated.isEmpty
        ? 0
        : rated.fold<double>(0, (s, p) => s + p.rating!) / rated.length;

    // Inverse document frequency of each keyword.
    final df = <String, int>{};
    for (final words in _keywords.values) {
      for (final w in words) {
        df[w] = (df[w] ?? 0) + 1;
      }
    }
    final n = catalog.length;

    // A word found in only one product can never link two products; it would
    // only dilute the shared words, so it is dropped (min document freq = 2).
    for (final words in _keywords.values) {
      words.removeWhere((w) => df[w]! < 2);
    }

    for (final p in catalog) {
      final keywordBlock = {
        for (final w in _keywords[p.id]!) w: log(n / df[w]!),
      };
      _normalize(keywordBlock);

      final vector = <String, double>{
        'cat:${p.category}': blockWeights['cat']!,
        'reg:${p.region}': blockWeights['reg']!,
        'price:${_priceBand[p.id]}': blockWeights['price']!,
        for (final e in keywordBlock.entries)
          'kw:${e.key}': e.value * blockWeights['kw']!,
      };
      _normalize(vector);
      _vectors[p.id] = vector;
    }
  }

  Set<String> _tokens(String text) =>
      RegExp(r'[a-zàâäçéèêëîïôöùûüÿœ]+')
          .allMatches(text.toLowerCase())
          .map((m) => m[0]!)
          .where((w) => w.length >= 4 && !_stopwords.contains(w))
          .toSet();

  static void _normalize(Map<String, double> v) {
    final norm = sqrt(v.values.fold<double>(0, (s, x) => s + x * x));
    if (norm == 0) return;
    v.updateAll((_, x) => x / norm);
  }

  static double _dot(Map<String, double> a, Map<String, double> b) {
    final (small, big) = a.length <= b.length ? (a, b) : (b, a);
    var sum = 0.0;
    small.forEach((k, x) => sum += x * (big[k] ?? 0));
    return sum;
  }

  double _quality(Product p) => (p.rating ?? _meanRating) / 5;

  // ---------------------------------------------------------------- queries

  /// Cosine similarity between two products, from 0 (nothing in common) to 1.
  double similarity(int a, int b) {
    final va = _vectors[a], vb = _vectors[b];
    if (va == null || vb == null) return 0;
    return _dot(va, vb);
  }

  /// "If you like this product, you will probably like these."
  List<Recommendation> similarTo(Product product, {int k = 4}) {
    final results = [
      for (final c in catalog)
        if (c.id != product.id && c.inStock)
          _explain(c, similarity(product.id, c.id), product),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return results.take(k).toList();
  }

  /// Personalised recommendations from the user's interactions.
  /// Products the user already interacted with are not recommended again.
  List<Recommendation> recommendFor({
    Iterable<int> viewed = const [],
    Iterable<int> favorites = const [],
    Iterable<int> boxed = const [],
    Iterable<int> purchased = const [],
    int k = 4,
  }) {
    final signals = <int, double>{};
    void addSignals(Iterable<int> ids, double weight) {
      for (final id in ids) {
        if (_byId.containsKey(id)) signals[id] = (signals[id] ?? 0) + weight;
      }
    }

    addSignals(viewed, viewWeight);
    addSignals(favorites, favoriteWeight);
    addSignals(boxed, boxWeight);
    addSignals(purchased, purchaseWeight);

    final candidates = catalog
        .where((p) => p.inStock && !signals.containsKey(p.id))
        .toList();

    // Cold start: nothing known about the user yet, show the best rated.
    if (signals.isEmpty) {
      candidates.sort((a, b) => _quality(b).compareTo(_quality(a)));
      return [for (final p in candidates.take(k)) Recommendation(p, _quality(p))];
    }

    // User profile = weighted average of the vectors they interacted with.
    final profile = <String, double>{};
    signals.forEach((id, weight) {
      _vectors[id]!.forEach((f, x) => profile[f] = (profile[f] ?? 0) + weight * x);
    });
    _normalize(profile);

    final results = <Recommendation>[];
    for (final c in candidates) {
      // Small quality bonus breaks ties between equally similar products.
      final score = _dot(profile, _vectors[c.id]!) + 0.1 * _quality(c);

      // Explanation: the interacted product that contributes the most.
      int? anchor;
      var best = 0.0;
      signals.forEach((id, weight) {
        final contribution = weight * similarity(id, c.id);
        if (contribution > best) {
          best = contribution;
          anchor = id;
        }
      });
      results.add(_explain(c, score, anchor == null ? null : _byId[anchor]));
    }
    results.sort((a, b) => b.score.compareTo(a.score));
    return results.take(k).toList();
  }

  Recommendation _explain(Product product, double score, Product? because) {
    if (because == null) return Recommendation(product, score);
    if (product.category == because.category) {
      return Recommendation(product, score,
          because: because, trait: SharedTrait.category);
    }
    if (product.region == because.region) {
      return Recommendation(product, score,
          because: because, trait: SharedTrait.region);
    }
    final shared = _keywords[product.id]!.intersection(_keywords[because.id]!);
    if (shared.isNotEmpty) {
      return Recommendation(product, score,
          because: because, trait: SharedTrait.keyword, keyword: shared.first);
    }
    if (_priceBand[product.id] == _priceBand[because.id]) {
      return Recommendation(product, score,
          because: because, trait: SharedTrait.price);
    }
    return Recommendation(product, score, because: because);
  }
}

/// What a recommended product has in common with the product it comes from.
enum SharedTrait { category, region, keyword, price }

class Recommendation {
  const Recommendation(
    this.product,
    this.score, {
    this.because,
    this.trait,
    this.keyword,
  });

  final Product product;
  final double score;

  /// The product that led to this recommendation (null for cold start).
  final Product? because;
  final SharedTrait? trait;

  /// Set when [trait] is [SharedTrait.keyword].
  final String? keyword;
}
