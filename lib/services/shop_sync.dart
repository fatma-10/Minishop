import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../admin/data/activity_tracker.dart';
import '../data/catalogue.dart' as seed;
import '../models/product.dart';
import '../models/product_photo.dart';
import '../shop_port.dart';

class ShopApi {
  static final base = Uri.http(
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2:$shopPort'
        : 'localhost:$shopPort',
  );

  Future<Map<String, dynamic>> request(
    String method,
    String path, [
    Object? data,
  ]) async {
    final client = http.Client();
    try {
      final request = http.Request(method, base.resolve(path));
      int timeoutSeconds = 4;

      // Photos travel as bytes. Product and activity requests use JSON.
      if (data is Uint8List) {
        final extension = request.url.queryParameters['ext'];
        request.headers['Content-Type'] = photoTypes[extension]!;
        request.bodyBytes = data;
        timeoutSeconds = 20;
      } else if (data != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.body = jsonEncode(data);
      }

      final response = await _send(
        client,
        request,
      ).timeout(Duration(seconds: timeoutSeconds));
      final text = utf8.decode(response.bodyBytes);
      final result = jsonDecode(text) as Map<String, dynamic>;
      if (response.statusCode >= 400) throw Exception(result['error']);
      return result;
    } finally {
      client.close();
    }
  }

  Future<http.Response> _send(http.Client client, http.Request request) async {
    final stream = await client.send(request);
    return http.Response.fromStream(stream);
  }
}

class ShopSync extends ChangeNotifier {
  final api = ShopApi();
  final activity = ValueNotifier(ActivityTracker());
  final offline = ValueNotifier(false);
  List<Product> products = seed.products;
  Set<int> favorites = {1};
  int nextId = 11;
  int catalogRevision = -1;
  int _revision = -1;
  int _lastSavedRevision = -1;
  bool _polling = false;
  Timer? _timer;

  bool toggleFavorite(int id) {
    final liked = !favorites.remove(id);
    if (liked) favorites.add(id);
    notifyListeners();
    return liked;
  }

  void start() {
    // Fetch once now and then once a second.
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => poll());
    poll();
  }

  Future<void> poll() async {
    if (_polling || _timer == null) return;
    _polling = true;
    try {
      final state = await api.request('GET', '/state');
      if (_timer == null) return;
      final revision = state['revision'] as int;
      if (revision > _revision && revision >= _lastSavedRevision) {
        _applyState(state);
        _revision = revision;
      }
      offline.value = false;
    } catch (_) {
      // A failed request leaves the last working catalogue on screen.
      if (_timer != null) offline.value = true;
    } finally {
      _polling = false;
    }
  }

  void _applyState(Map<String, dynamic> state) {
    final newFavorites = Set<int>.from(state['favorites']);
    final newActivity = ActivityTracker.fromJson(state['activity']);
    final newCatalogRevision = state['catalogRevision'] as int;
    final productsChanged = newCatalogRevision != catalogRevision;
    final favoritesChanged = !setEquals(newFavorites, favorites);

    // Build the whole list before replacing what the shop currently shows.
    if (productsChanged) {
      final newProducts = <Product>[];
      for (final item in state['products']) {
        newProducts.add(Product.fromJson(item));
      }
      nextId = state['nextId'] as int;
      products = newProducts;
      catalogRevision = newCatalogRevision;
    }

    favorites = newFavorites;
    activity.value = newActivity;
    if (productsChanged || favoritesChanged) notifyListeners();
  }

  Future<void> change(String method, String path, [Object? body]) async {
    final result = await api.request(method, path, body);
    if (_timer == null) return;
    // Discard a poll that started before this mutation was saved.
    final revision = result['revision'] as int;
    if (revision > _lastSavedRevision) _lastSavedRevision = revision;
    await poll();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    activity.dispose();
    offline.dispose();
    super.dispose();
  }
}
