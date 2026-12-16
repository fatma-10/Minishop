import 'dart:convert';
import 'dart:io';

import '../server/server.dart';
import '../server/json_store.dart';

import 'package:minishop/data/catalogue.dart';

Future<void> main() async {
  final dir = Directory.systemTemp.createTempSync('minishop');
  final file = File('${dir.path}/data/minishop.json');
  var server = await serve(JsonStore(file), 0);
  final client = HttpClient();
  void check(bool value) {
    if (!value) throw StateError('Check failed');
  }

  Future<dynamic> call(
    String method,
    String path, [
    Object? body,
    int status = 200,
  ]) async {
    final req = await client.open(method, '127.0.0.1', server.port, path);
    req.headers.set('origin', 'http://localhost:5000');
    if (body != null) {
      req.add(utf8.encode(body is String ? body : jsonEncode(body)));
    }
    final res = await req.close();
    final data = await utf8.decoder.bind(res).join();
    if (res.statusCode != status) {
      throw StateError('$method $path ${res.statusCode} $data');
    }
    check(
      res.headers.value('access-control-allow-origin') ==
          'http://localhost:5000',
    );
    return data.isEmpty ? null : jsonDecode(data);
  }

  final bytes = File(products.first.photo).readAsBytesSync();
  Future<String?> upload(
    String ext,
    String mime,
    List<int> data,
    int expected,
  ) async {
    final req = await client.post('127.0.0.1', server.port, '/upload?ext=$ext');
    req.headers.contentType = ContentType.parse(mime);
    req.add(data);
    final res = await req.close();
    final json = jsonDecode(await utf8.decoder.bind(res).join());
    if (res.statusCode != expected) throw StateError('$expected $json');
    return json['path'];
  }

  Future<void> verifyImage(String path) async {
    final req = await client.get('127.0.0.1', server.port, path);
    final res = await req.close();
    check(
      res.statusCode == 200 &&
          res.headers.contentType?.mimeType == 'image/jpeg',
    );
    final received = await res.fold<List<int>>(
      [],
      (all, part) => all..addAll(part),
    );
    check(base64Encode(received) == base64Encode(bytes));
  }

  try {
    check(file.existsSync());
    await call('GET', '/health');
    await call('OPTIONS', '/products', null, 204);
    check(jsonEncode(await call('GET', '/products')) == jsonEncode(products));
    final p = products.first.toJson()..['id'] = 11;
    await upload('txt', 'image/jpeg', bytes, 415);
    await upload('png', 'image/jpeg', bytes, 415);
    await upload('jpg', 'image/jpeg', [1, 2, 3], 400);
    await upload('jpg', 'image/jpeg', List.filled(5 * 1024 * 1024 + 1, 0), 413);
    await call('POST', '/products', {
      ...p,
      'photo': '/uploads/product_123.png',
    }, 400);
    final path = (await upload('jpg', 'image/jpeg', bytes, 201))!;
    await verifyImage(path);
    p['photo'] = path;
    await call('POST', '/products', '{', 400);
    await call('POST', '/products', {...p, 'stock': -1}, 400);
    await call('POST', '/products', p, 201);
    await call('POST', '/products', p, 409);
    for (final type in ['favorite', 'add', 'remove', 'unfavorite']) {
      await call('POST', '/activity', {'type': type, 'id': 11});
    }
    await call('POST', '/activity', {
      'type': 'submit',
      'ids': [11, 11, 11, 11],
      'catalogRevision': 1,
    });
    final replacement = (await upload('jpeg', 'image/jpeg', bytes, 201))!;
    check(replacement != path);
    p
      ..['photo'] = replacement
      ..['price'] = 12
      ..['stock'] = 0;
    await call('PUT', '/products/11', p);
    await call('POST', '/activity', {
      'type': 'submit',
      'ids': [11],
      'catalogRevision': 2,
    }, 409);
    await Future.wait(
      List.generate(
        20,
        (_) => call('POST', '/activity', {'type': 'view', 'id': 11}),
      ),
    );
    await server.close(force: true);
    server = await serve(JsonStore(file), 0);
    final state = await call('GET', '/state');
    check(state['products'].last['photo'] == replacement);
    check(state['activity']['byProduct']['view']['11'] == 20);
    check(state['activity']['recent'].length == 20);
    await verifyImage(replacement);
    await verifyImage(path);
    check(
      state['products'].last['price'] == 12 &&
          state['products'].last['stock'] == 0,
    );
    check(state['activity']['views'] == 20 && state['revision'] == 27);
    final box = state['submissions'].single;
    check(
      box['items'].single['quantity'] == 4 &&
          box['items'].single['price'] == 38 &&
          box['total'] == 129.2,
    );
    Directory('${file.path}.tmp').createSync();
    await call('DELETE', '/products/11', null, 500);
    check((await call('GET', '/state'))['revision'] == 27);
    Directory('${file.path}.tmp').deleteSync();
    await call('DELETE', '/products/11');
    await call('DELETE', '/products/11', null, 404);
    await verifyImage(replacement);
    check((await call('GET', '/products')).length == 10);
    stdout.writeln('Server checks passed');
  } finally {
    client.close(force: true);
    await server.close(force: true);
    dir.deleteSync(recursive: true);
  }
}
