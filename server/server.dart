import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:minishop/models/product_photo.dart';

import 'package:minishop/shop_port.dart';

import 'json_store.dart';

Future<void> main() async {
  final store = JsonStore(
    File.fromUri(Platform.script.resolve('data/minishop.json')),
  );
  final server = await serve(store, shopPort);
  stdout.writeln(
    'MiniShop listening on ${server.address.address}:${server.port}',
  );
}

Future<HttpServer> serve(JsonStore store, int port) async {
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  server.listen((request) async {
    final response = request.response;
    final origin = request.headers.value('origin');
    if (origin != null &&
        ['localhost', '127.0.0.1'].contains(Uri.tryParse(origin)?.host)) {
      response.headers.set('Access-Control-Allow-Origin', origin);
    }
    response.headers
      ..set('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type')
      ..set('Cache-Control', 'no-store')
      ..contentType = ContentType.json;
    void reply(int status, Object data) {
      response.statusCode = status;
      response.write(jsonEncode(data));
    }

    try {
      final method = request.method;
      final path = request.uri.path;
      if (method == 'OPTIONS') {
        response.statusCode = 204;
      } else if (method == 'POST' && path == '/upload') {
        final extension = request.uri.queryParameters['ext']?.toLowerCase();
        if (extension == null ||
            !photoTypes.containsKey(extension) ||
            request.headers.contentType?.mimeType != photoTypes[extension]) {
          await request.drain<void>();
          throw ApiError(
            415,
            'Choose a JPG, PNG or WebP image with a matching file type.',
          );
        }
        final buffer = BytesBuilder(copy: false);
        var size = 0;
        await for (final chunk in request) {
          size += chunk.length;
          if (size <= maxPhotoBytes) buffer.add(chunk);
        }
        if (size > maxPhotoBytes) throw ApiError(413, 'Image exceeds 5 MB.');
        final bytes = buffer.takeBytes();
        if (!matchesPhoto(extension, bytes)) {
          throw ApiError(400, 'Invalid image contents.');
        }
        store.uploads.createSync(recursive: true);
        final name =
            'product_${DateTime.now().microsecondsSinceEpoch}.$extension';
        final file = File('${store.uploads.path}/$name');
        file.createSync(exclusive: true);
        file.writeAsBytesSync(bytes, flush: true);
        reply(201, {'path': '/uploads/$name'});
      } else if (method == 'GET' && path.startsWith('/uploads/')) {
        final file = store.uploadedPhoto(path);
        if (file == null) throw ApiError(404, 'Image not found');
        response.headers.contentType = ContentType.parse(
          photoTypes[path.split('.').last]!,
        );
        response.add(await file.readAsBytes());
      } else if (method == 'GET') {
        switch (path) {
          case '/health':
            reply(200, {'ok': true});
          case '/state':
            reply(200, store.state);
          case '/products':
            reply(200, store.state['products']);
          default:
            throw ApiError(404, 'Unknown endpoint');
        }
      } else {
        int? id;
        if ((method == 'PUT' || method == 'DELETE') &&
            path.startsWith('/products/')) {
          id = int.tryParse(path.substring('/products/'.length));
          if (id == null || id <= 0) throw ApiError(400, 'Invalid product ID');
        } else if (method != 'POST' ||
            !['/products', '/activity'].contains(path)) {
          throw ApiError(405, 'Unsupported request');
        }
        final body = method == 'DELETE'
            ? <String, dynamic>{}
            : jsonDecode(await utf8.decoder.bind(request).join());
        if (body is! Json) throw ApiError(400, 'Expected a JSON object');
        store.mutate(method, id, body, activity: path == '/activity');
        reply(method == 'POST' && path == '/products' ? 201 : 200, {
          'revision': store.state['revision'],
        });
      }
    } on ApiError catch (e) {
      reply(e.status, {'error': e.message});
    } on FormatException catch (e) {
      reply(400, {'error': e.message});
    } on FileSystemException catch (e) {
      stderr.writeln(e);
      reply(500, {
        'error': request.uri.path.startsWith('/upload')
            ? 'Could not access image storage.'
            : 'Could not save minishop.json',
      });
    } catch (e) {
      stderr.writeln(e);
      reply(500, {'error': 'Could not process request'});
    } finally {
      await response.close();
    }
  });
  return server;
}
