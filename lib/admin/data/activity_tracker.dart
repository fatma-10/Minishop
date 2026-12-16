class ActivityTracker {
  int views = 0;
  int productsAdded = 0;
  int productsRemoved = 0;
  int favoritesAdded = 0;
  int favoritesRemoved = 0;
  int boxesSubmitted = 0;

  final recent = <Map<String, dynamic>>[];
  final byProduct = <String, Map<String, int>>{};

  ActivityTracker();

  ActivityTracker.fromJson(Map<String, dynamic> data) {
    views = data['views'];
    productsAdded = data['productsAdded'];
    productsRemoved = data['productsRemoved'];
    favoritesAdded = data['favoritesAdded'];
    favoritesRemoved = data['favoritesRemoved'];
    boxesSubmitted = data['boxesSubmitted'];

    // Older files only have totals. Leave their history empty.
    final List events = data['recent'] ?? [];
    for (final event in events) {
      recent.add(event);
    }
    final Map counts = data['byProduct'] ?? {};
    for (final type in counts.keys) {
      byProduct[type] = Map<String, int>.from(counts[type]);
    }
  }

  void log(String type, {int? id, String? title}) {
    // Only these three events contribute to the product rankings.
    final ranked = type == 'view' || type == 'favorite' || type == 'add';
    if (id != null && ranked) {
      final counts = byProduct[type] ?? <String, int>{};
      final key = id.toString();
      counts[key] = (counts[key] ?? 0) + 1;
      byProduct[type] = counts;
    }

    final event = <String, dynamic>{
      'type': type,
      'date': DateTime.now().toUtc().toIso8601String(),
    };
    if (title != null) event['title'] = title;
    recent.insert(0, event);
    if (recent.length > 20) recent.removeLast();
  }

  Map<String, dynamic> toJson() => {
    'recent': recent,
    'byProduct': byProduct,
    'productsAdded': productsAdded,
    'productsRemoved': productsRemoved,
    'favoritesAdded': favoritesAdded,
    'favoritesRemoved': favoritesRemoved,
    'boxesSubmitted': boxesSubmitted,
    'views': views,
  };
}
