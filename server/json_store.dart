import 'dart:convert';
import 'dart:io';

import 'package:minishop/admin/data/activity_tracker.dart';
import 'package:minishop/data/catalogue.dart';
import 'package:minishop/models/product.dart';

typedef Json = Map<String, dynamic>;

class ApiError implements Exception {
  final int status;
  final String message;
  ApiError(this.status, this.message);
}

class JsonStore {
  final File file;
  Directory get uploads => Directory('${file.parent.parent.path}/uploads');

  File? uploadedPhoto(String path) {
    if (!RegExp(r'^/uploads/product_[0-9]+\.(jpg|jpeg|png|webp)$')
        .hasMatch(path)) {
      return null;
    }
    final photo = File('${uploads.path}/${path.split('/').last}');
    return photo.existsSync() ? photo : null;
  }

  late Json state;
  JsonStore(this.file) {
    if (file.existsSync()) {
      state = jsonDecode(file.readAsStringSync()) as Json;
      for (final p in state['products']) {
        Product.fromJson(p);
      }
      ActivityTracker.fromJson(state['activity']);
    } else {
      file.parent.createSync(recursive: true);
      save({
        'revision': 0,
        'catalogRevision': 0,
        'nextId': products.last.id + 1,
        'products': products.map((p) => p.toJson()).toList(),
        'activity': ActivityTracker().toJson(),
        'favorites': [1],
        'submissions': [],
      });
    }
  }

  void save(Json next) {
    final temp = File('${file.path}.tmp');
    temp.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(next),
      flush: true,
    );
    temp.renameSync(file.path);
    state = next;
  }

  // No await: one isolate completes each change before starting the next.
  // Only publish the copy after the replacement succeeds.
  void mutate(String method, int? id, Json body, {bool activity = false}) {
    final next = jsonDecode(jsonEncode(state)) as Json;
    final list = (next['products'] as List).cast<Json>();
    if (activity) {
      record(next, list, body);
    } else {
      final index = list.indexWhere((p) => p['id'] == id);
      if (method != 'POST' && index < 0) {
        throw ApiError(404, 'Product not found');
      }
      if (method == 'DELETE') {
        list.removeAt(index);
        next['favorites'].remove(id);
      } else {
        final p = Product.fromJson(body);
        if (!products.any((x) => x.category == p.category) ||
            !products.any((x) => x.region == p.region) ||
            (!products.any((x) => x.photo == p.photo) &&
                uploadedPhoto(p.photo) == null)) {
          throw ApiError(400, 'Unknown category, region or photo');
        }
        if (method == 'POST') {
          if (list.any((x) => x['id'] == p.id)) {
            throw ApiError(409, 'Duplicate product ID');
          }
          list.add(p.toJson());
          if (p.id >= next['nextId']) next['nextId'] = p.id + 1;
        } else {
          if (p.id != id) throw ApiError(400, 'Product ID cannot change');
          list[index] = p.toJson();
        }
      }
      next['catalogRevision']++;
    }
    next['revision']++;
    save(next);
  }

  void record(Json next, List<Json> list, Json body) {
    final tracker = ActivityTracker.fromJson(next['activity']);
    final favorites = next['favorites'] as List;
    Json lookup(dynamic id) {
      if (id is! int || id <= 0) throw ApiError(400, 'Invalid product ID');
      return list.firstWhere(
        (p) => p['id'] == id,
        orElse: () => throw ApiError(404, 'Product not found'),
      );
    }

    if (body['type'] == 'submit') {
      final ids = body['ids'];
      if (ids is! List ||
          ids.isEmpty ||
          ids.length > 4 ||
          ids.any((id) => id is! int)) {
        throw ApiError(400, 'Expected 1 to 4 product IDs');
      }
      if (body['catalogRevision'] != next['catalogRevision']) {
        throw ApiError(409, 'Catalogue changed. Review the gift box.');
      }
      final items = <Json>[];
      double subtotal = 0;
      for (final id in ids.toSet()) {
        final p = lookup(id);
        final quantity = ids.where((i) => i == id).length;
        if (quantity > p['stock']) throw ApiError(409, 'Insufficient stock');
        items.add({
          'id': id,
          'title': p['title'],
          'price': p['price'],
          'quantity': quantity,
        });
      }
      for (final id in ids) {
        subtotal += lookup(id)['price'] as num;
      }
      final discounted = ids.length == 4 ? subtotal - subtotal * .15 : subtotal;
      next['submissions'].add({
        'date': DateTime.now().toUtc().toIso8601String(),
        'items': items,
        'total': discounted + (discounted >= 100 ? 0 : 7),
      });
      tracker.boxesSubmitted++;
      tracker.log('submit');
    } else {
      final p = lookup(body['id']);
      final id = p['id'];
      switch (body['type']) {
        case 'view':
          tracker.views++;
        case 'favorite':
          if (favorites.contains(id)) return;
          favorites.add(id);
          tracker.favoritesAdded++;
        case 'unfavorite':
          if (!favorites.remove(id)) return;
          tracker.favoritesRemoved++;
        case 'add':
          if (p['stock'] == 0) throw ApiError(409, 'Out of stock');
          tracker.productsAdded++;
        case 'remove':
          tracker.productsRemoved++;
        default:
          throw ApiError(400, 'Unknown activity');
      }
      tracker.log(body['type'], id: id, title: p['title']);
    }
    next['activity'] = tracker.toJson();
  }
}
