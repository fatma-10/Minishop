import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minishop/admin/screens/admin_dashboard_screen.dart';
import 'package:minishop/data/catalogue.dart';
import 'package:minishop/main.dart';
import 'package:minishop/services/shop_sync.dart';

import '../server/json_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // The default square test font makes the shop's French labels too wide.
    final root = Platform.environment['FLUTTER_ROOT'];
    final font = File(
      '$root/bin/cache/artifacts/material_fonts/roboto-regular.ttf',
    );
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync()))))
        .load();
  });
  late Directory directory;
  late JsonStore store;
  setUp(() {
    directory = Directory.systemTemp.createTempSync('shop_widget');
    store = JsonStore(File('${directory.path}/minishop.json'));
  });
  tearDown(() => directory.deleteSync(recursive: true));

  http.Client client() => MockClient((req) async {
    if (req.method != 'GET') {
      final path = req.url.pathSegments;
      store.mutate(
        req.method,
        path.length == 2 ? int.parse(path.last) : null,
        req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body),
        activity: path.first == 'activity',
      );
    }
    return http.Response.bytes(utf8.encode(jsonEncode(store.state)), 200);
  });

  testWidgets('Two clients share activity and recover after a missed update', (
    tester,
  ) async {
    var online = true;
    await http.runWithClient(
      () async {
        final shop = ShopSync()..start();
        final admin = ShopSync()..start();
        await tester.pump();
        const tick = Duration(seconds: 1);
        expect(shop.catalogRevision, 0);
        final item = products.first.toJson()..['id'] = admin.nextId;
        await admin.change('POST', '/products', item);
        await tester.pump(tick);
        expect(shop.products.last.id, 11);
        final catalog = shop.products;
        for (final type in ['view', 'favorite', 'add']) {
          await shop.change('POST', '/activity', {'type': type, 'id': 11});
        }
        await shop.change('POST', '/activity', {
          'type': 'submit',
          'ids': [11],
          'catalogRevision': shop.catalogRevision,
        });
        await tester.pump(tick);
        expect(identical(catalog, shop.products), isTrue);
        expect(admin.activity.value.views, 1);
        expect(admin.activity.value.favoritesAdded, 1);
        expect(admin.activity.value.productsAdded, 1);
        expect(admin.activity.value.boxesSubmitted, 1);
        expect(admin.products.last.stock, products.first.stock);
        online = false;
        item['stock'] = 0;
        store.mutate('PUT', 11, item);
        await tester.pump(tick);
        expect(shop.offline.value, isTrue);
        expect(shop.products.last.inStock, isTrue);
        online = true;
        await tester.pump(tick);
        expect(shop.products.last.inStock, isFalse);
        await admin.change('DELETE', '/products/11');
        await tester.pump(tick);
        expect(shop.products.length, 10);
        expect(shop.favorites.contains(11), isFalse);
        shop.dispose();
        admin.dispose();
      },
      () => online
          ? client()
          : MockClient((_) async => throw http.ClientException('offline')),
    );
  });

  testWidgets('Shop filters, live details, favorites and gift box', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.binding.setSurfaceSize(const Size(460, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MyApp());
      expect(find.byTooltip('MiniShop Admin'), findsNothing);
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.tap(find.text(label).first);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byIcon(Icons.grid_view));
      await tester.pumpAndSettle();
      await tap('Huiles');
      expect(find.text(products[1].title), findsNothing);
      await tap(products.first.title);
      expect(store.state['activity']['views'], 1);
      await tester.tap(find.byIcon(Icons.favorite).first);
      await tester.pumpAndSettle();
      expect(store.state['favorites'], isEmpty);
      final oil = products.first.toJson()..['price'] = 42;
      store.mutate('PUT', 1, oil);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('42,00 DT'), findsWidgets);
      await tap('Ajouter au coffret');
      expect(store.state['activity']['productsAdded'], 1);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      oil['price'] = 43;
      store.mutate('PUT', 1, oil);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('50,00 DT'), findsOneWidget);
      await tap('Envoyer le coffret');
      expect(store.state['submissions'].single['total'], 50);
      await tester.pumpWidget(const SizedBox());
    }, client);
  });

  testWidgets('Admin français – sections, activité et produits', (
    tester,
  ) async {
    await http.runWithClient(() async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1500);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: AdminDashboardScreen()));
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.tap(find.text(label).first);
        await tester.pumpAndSettle();
      }

      expect(find.text('Valeur estimée du stock'), findsOneWidget);
      // The temporary store starts with the ten original products.
      expect(find.text('5123,00 DT'), findsOneWidget);
      expect(find.text('352'), findsOneWidget);
      expect(find.text('Disponible (6 et plus)'), findsOneWidget);
      expect(find.text('Stock faible (1 à 5)'), findsOneWidget);
      expect(find.text('En rupture (0)'), findsOneWidget);
      await tap('Gestion du stock');
      expect(find.text('Stock par catégorie'), findsOneWidget);
      expect(find.text('Stock par région'), findsOneWidget);
      await tap('Clients et activité');
      store.mutate('POST', null, {'type': 'view', 'id': 1}, activity: true);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Consultation'), findsOneWidget);
      expect(find.text(products.first.title), findsOneWidget);
      await tap('Produits');
      for (final option in ['Huiles', 'Sfax']) {
        final menus = find.text('Tous');
        await tester.tap(option == 'Huiles' ? menus.first : menus.last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
        expect(find.text(products.first.title), findsOneWidget);
        expect(find.text(products[1].title), findsNothing);
        await tap('Réinitialiser');
        expect(find.text(products[1].title), findsOneWidget);
      }
      await tester.enterText(
        find.byType(TextField).first,
        products.first.titleAr,
      );
      await tester.pumpAndSettle();
      expect(find.text('1 produit'), findsOneWidget);
      await tap('Réinitialiser');
      await tap('En rupture');
      expect(find.text(products.first.title), findsNothing);
      await tap('En rupture');
      expect(find.text(products.first.title), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.tap(find.byTooltip('Modifier').first);
      await tester.pumpAndSettle();
      expect(fields, findsNWidgets(7));
      await tester.enterText(fields.at(3), '11,50');
      await tester.enterText(fields.at(4), '0');
      await tap('Enregistrer');
      final edited = store.state['products'].first;
      expect(edited, {...products.first.toJson(), 'price': 11.5, 'stock': 0});

      await tap('Ajouter un produit');
      await tap('Enregistrer');
      expect(find.text('Champ obligatoire'), findsNWidgets(7));
      final values = [
        'Test épice',
        'فلفل',
        'Description',
        '-1',
        '1.2',
        'Ferme',
        'Hiver',
      ];
      for (int i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      await tap('Enregistrer');
      expect(find.text('Saisissez un prix positif ou nul.'), findsOneWidget);
      expect(find.text('Saisissez un entier positif ou nul.'), findsOneWidget);
      await tester.enterText(fields.at(3), '10');
      await tester.enterText(fields.at(4), '5');
      final nextId = store.state['nextId'];
      await tap('Enregistrer');
      expect(store.state['products'].last['id'], nextId);
      expect(store.state['products'].last['rating'], isNull);
      await tester.enterText(find.byType(TextField).first, 'ÉPICE');
      await tester.pumpAndSettle();
      expect(find.text('Test épice'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'test épice');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Supprimer'));
      await tester.pumpAndSettle();
      await tap('Annuler');
      expect(store.state['products'].last['id'], nextId);
      await tester.tap(find.byTooltip('Supprimer'));
      await tester.pumpAndSettle();
      await tap('Supprimer');
      expect(find.text('Aucun produit à afficher.'), findsOneWidget);
      expect(store.state['products'].length, products.length);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ouvrir le menu'));
      await tester.pumpAndSettle();
      await tap('Gestion du stock');
      expect(find.text('Stocks les plus bas'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, client);
  });

  testWidgets('Dashboard chart, product search, edit and delete', (
    tester,
  ) async {
    await http.runWithClient(() async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1500);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: AdminDashboardScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Stock status'), findsOneWidget);
      expect(find.text('Est. inventory value'), findsOneWidget);
      await tester.tap(find.text('Inventory'));
      await tester.pumpAndSettle();
      expect(find.text('Stock by category'), findsOneWidget);
      expect(find.text('Stock by region'), findsOneWidget);
      await tester.tap(find.text('Customers & Activity'));
      await tester.pumpAndSettle();
      store.mutate('POST', null, {'type': 'view', 'id': 1}, activity: true);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Viewed · ${products.first.title}'), findsOneWidget);
      await tester.tap(find.text('Products'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New product'));
      await tester.pumpAndSettle();
      expect(find.text('Upload Image'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsWidgets);
      final values = [
        'Harissa test',
        'هريسة',
        'Description',
        '10',
        '8',
        '',
        'Producer',
        'Season',
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(find.byType(TextFormField).at(i), values[i]);
      }
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(store.state['products'].length, 11);
      await tester.enterText(find.byType(TextField).first, 'Harissa test');
      await tester.pumpAndSettle();
      expect(find.text(products.first.title), findsNothing);
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(3), '11');
      await tester.enterText(find.byType(TextFormField).at(4), '0');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('11,00 DT'), findsOneWidget);
      expect(find.textContaining('Out of stock · 0'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No products found.'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text(products.first.title), findsOneWidget);
      for (final option in ['Huiles', 'Sfax', 'Available']) {
        await tester.tap(find.text('All').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(option).last);
        await tester.pumpAndSettle();
        expect(find.text(products.first.title), findsOneWidget);
        expect(find.text(products[1].title), findsNothing);
      }
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text(products[1].title), findsOneWidget);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      for (final label in ['Inventory', 'Customers & Activity', 'Overview']) {
        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
    }, client);
  });
}
