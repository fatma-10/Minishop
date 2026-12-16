import 'package:flutter/material.dart';

import '../services/shop_sync.dart';
import '../widgets/product_image.dart';
import '../data/products_data.dart';
import '../models/product.dart';
import '../recommendation/recommender.dart';
import '../utils/catalog_utils.dart';
import 'product_detail_screen.dart';
import '../widgets/product_tile.dart';
import '../widgets/recommendation_card.dart';

const sea = Color(0xFF0D4A57);
const turquoise = Color(0xFF1AA59F);

class HomeScreen extends StatefulWidget {
  final bool isNightMode;
  final VoidCallback onToggleNightMode;
  const HomeScreen({
    super.key,
    required this.isNightMode,
    required this.onToggleNightMode,
  });
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isArabic = false;
  int page = 0;
  String category = 'Tout';
  String region = 'Toutes';
  String query = '';
  final sync = ShopSync();
  List<Product> get products => sync.products;
  Set<int> get favorites => sync.favorites;
  bool sending = false;
  final List<Product> box = [];
  late Recommender recommender = Recommender(products);
  // Interaction history used by the recommender (most recent last).
  final List<int> viewed = [];
  final List<int> purchased = [];
  final Map<String, String> stamps = {'Sfax': '03 NOV', 'Nabeul': '12 DÉC'};
  int ribbon = 0;
  String recipient = '';
  String note = '';
  String senderName = '';
  List<Product> lastOrderProducts = [];
  double lastOrderTotal = 0;
  DateTime? lastOrderDate;
  final TextEditingController searchController = TextEditingController();

  Color get ink =>
      widget.isNightMode ? const Color(0xFFE5F2F2) : const Color(0xFF12303A);
  Color get muted =>
      widget.isNightMode ? const Color(0xFF8FB0B5) : const Color(0xFF628089);
  Color get soft =>
      widget.isNightMode ? const Color(0xFF173A41) : const Color(0xFFEEF6F6);
  Color get line =>
      widget.isNightMode ? const Color(0xFF25474F) : const Color(0xFFDBE8E9);
  Color get surface =>
      widget.isNightMode ? const Color(0xFF0F2A31) : Colors.white;
  String tr(String french, String arabic) => isArabic ? arabic : french;

  @override
  void initState() {
    super.initState();
    sync
      ..addListener(refreshShop)
      ..start();
  }

  Product? current(int id) => products.where((p) => p.id == id).firstOrNull;

  void refreshShop() {
    final before = box.length;
    setState(() {
      if (identical(recommender.catalog, products)) return;
      recommender = Recommender(products);
      if (!products.any((p) => p.category == category)) category = 'Tout';
      final previous = List.of(box);
      box.clear();
      for (final item in previous) {
        final p = current(item.id);
        if (p != null && box.where((x) => x.id == p.id).length < p.stock) {
          box.add(p);
        }
      }
    });
    if (before != box.length) {
      toast(
        tr(
          'Produits indisponibles retirés. Vérifiez le coffret.',
          'تم حذف المنتجات غير المتوفرة. راجع الصندوق.',
        ),
      );
    }
  }

  Future<void> record(String type, int id) async {
    try {
      await sync.change('POST', '/activity', {'type': type, 'id': id});
    } catch (_) {
      if (mounted && type != 'view') {
        toast(tr('Activité non synchronisée.', 'تعذرت المزامنة.'));
      }
    }
  }

  @override
  void dispose() {
    sync.dispose();
    searchController.dispose();
    super.dispose();
  }

  List<Product> get filtered {
    final categoryProducts = category == 'Tout'
        ? products
        : byCategory(products, category);
    return categoryProducts
        .where(
          (p) =>
              (region == 'Toutes' || p.region == region) &&
              ('${p.title} ${p.titleAr} ${p.region} ${arabicRegions[p.region]} ${p.category}'
                  .toLowerCase()
                  .contains(query.trim().toLowerCase())),
        )
        .toList();
  }

  void add(Product item) {
    if (sending) return;
    final p = current(item.id);
    if (p == null || box.where((x) => x.id == item.id).length >= p.stock) {
      toast(tr('Stock insuffisant.', 'المخزون غير كافٍ.'));
      return;
    }
    if (box.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le coffret est plein (4 produits).')),
      );
      return;
    }
    setState(() => box.add(p));
    record('add', p.id);
  }

  void toggleFavorite(int id) {
    if (current(id) == null) return;
    final liked = sync.toggleFavorite(id);
    record(liked ? 'favorite' : 'unfavorite', id);
  }

  Future<void> sendBox() async {
    if (sending || box.isEmpty) return;
    final orderedProducts = List<Product>.from(box);
    setState(() => sending = true);
    try {
      await sync.change('POST', '/activity', {
        'type': 'submit',
        'ids': orderedProducts.map((p) => p.id).toList(),
        'catalogRevision': sync.catalogRevision,
      });
    } catch (_) {
      if (mounted) {
        setState(() => sending = false);
        toast(
          tr(
            'Envoi non confirmé. Vérifiez la connexion et le coffret.',
            'لم يتم تأكيد الإرسال. تحقق من الاتصال والصندوق.',
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    sending = false;
    final subtotal = orderedProducts.fold<double>(0, (sum, p) => sum + p.price);
    final discount = orderedProducts.length == 4 ? subtotal * .15 : 0.0;
    final shipping = subtotal - discount >= 100 ? 0.0 : 7.0;
    final date = DateTime.now();
    final stampDate =
        '${date.day.toString().padLeft(2, '0')} ${['JAN', 'FÉV', 'MAR', 'AVR', 'MAI', 'JUN', 'JUL', 'AOÛ', 'SEP', 'OCT', 'NOV', 'DÉC'][date.month - 1]}';
    setState(() {
      for (final product in orderedProducts) {
        stamps.putIfAbsent(product.region, () => stampDate);
      }
      lastOrderProducts = orderedProducts;
      purchased.addAll(orderedProducts.map((p) => p.id));
      lastOrderTotal = subtotal - discount + shipping;
      lastOrderDate = date;
      box.clear();
      note = '';
      recipient = '';
      senderName = '';
      page = 3;
    });
    toast(
      tr(
        'Coffret envoyé. Un nouveau tampon t’attend.',
        'تم إرسال الصندوق. ختم جديد بانتظارك.',
      ),
    );
  }

  void toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: surface,
        appBar: AppBar(
          titleSpacing: 12,
          title: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(Icons.auto_awesome, color: turquoise),
                SizedBox(width: 8),
                Text(
                  'Kunouz',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: turquoise,
                    fontSize: 24,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            IconButton(
              tooltip: tr('Mode nuit', 'الوضع الليلي'),
              onPressed: widget.onToggleNightMode,
              icon: Icon(
                widget.isNightMode ? Icons.light_mode : Icons.dark_mode,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => isArabic = !isArabic),
              child: Text(isArabic ? 'Français' : 'العربية'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: page == 0
            ? homePage()
            : page == 1
            ? shopPage()
            : page == 2
            ? favoritesPage()
            : page == 3
            ? passportPage()
            : boxPage(),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFFF4A23A),
          foregroundColor: sea,
          onPressed: () => setState(() => page = 4),
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.card_giftcard, size: 28),
              ),
              if (box.isNotEmpty)
                CircleAvatar(
                  radius: 10,
                  backgroundColor: sea,
                  child: Text(
                    '${box.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: page == 4 ? 0 : page,
          onDestinationSelected: (i) => setState(() => page = i),
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: tr('Accueil', 'الرئيسية'),
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view),
              label: tr('Boutique', 'المتجر'),
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              label: tr('Favoris', 'المفضلة'),
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              label: tr('Passeport', 'جواز السفر'),
            ),
          ],
        ),
      ),
    );
  }

  Widget homePage() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
    children: [
      Row(
        children: [
          Icon(Icons.location_on_outlined, color: muted, size: 18),
          const SizedBox(width: 6),
          Text(
            tr(
              'Tunis · Livraison partout en Tunisie',
              'توصيل إلى كل أنحاء تونس',
            ),
            style: TextStyle(color: muted),
          ),
        ],
      ),
      const SizedBox(height: 14),
      searchField(
        onChanged: (v) => setState(() => query = v),
        onTap: () => setState(() => page = 1),
      ),
      const SizedBox(height: 16),
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 270,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/hero_sidi_bou_said.png', fit: BoxFit.cover),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      Color(0xDD0D4A57),
                      Color(0x332E78B7),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      tr(
                        'Goûte la Tunisie, région par région',
                        'تذوّق تونس، جهة بعد جهة',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        height: 1.15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Chaque région découverte ajoute un tampon.',
                        'كل جهة تكتشفها تمنحك ختماً.',
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: regionColors.keys
                          .map(
                            (r) => Container(
                              margin: const EdgeInsets.only(right: 6),
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: stamps.containsKey(r)
                                    ? regionColors[r]
                                    : Colors.transparent,
                                border: Border.all(
                                  color: Colors.white70,
                                  width: 2,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() => page = 3),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: sea,
                      ),
                      child: Text(tr('Ouvrir mon passeport', 'افتح جواز سفري')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      sectionTitle(tr('Les régions', 'الجهات')),
      SizedBox(
        height: 132,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: regionColors.keys
              .map(
                (r) => GestureDetector(
                  onTap: () => setState(() {
                    region = r;
                    page = 1;
                  }),
                  child: Container(
                    width: 108,
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: surface,
                      border: Border.all(color: line),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            regionPhotos[r]!,
                            width: 92,
                            height: 65,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isArabic ? arabicRegions[r]! : r,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${products.where((p) => p.region == r).length} ${tr('produits', 'منتجات')}',
                          style: TextStyle(fontSize: 10, color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
      sectionTitle(tr('Pour toi', 'لك')),
      recommendationRow(
        recommender.recommendFor(
          viewed: viewed,
          favorites: favorites,
          boxed: box.map((p) => p.id),
          purchased: purchased,
        ),
      ),
      sectionTitle(tr('Dernière commande', 'آخر طلب')),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surface,
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: lastOrderDate == null
            ? Text(
                tr('Tes commandes apparaîtront ici.', 'ستظهر طلباتك هنا.'),
                style: TextStyle(color: muted),
              )
            : Row(
                children: [
                  SizedBox(
                    width: 60,
                    height: 52,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: productPhoto(
                        lastOrderProducts.first.photo,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${tr('Commande du', 'طلب بتاريخ')} ${lastOrderDate!.day}/${lastOrderDate!.month}\n${lastOrderProducts.length} ${tr('produits', 'منتجات')} · ${lastOrderTotal.toStringAsFixed(2)} DT',
                      style: TextStyle(color: muted),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      for (final product in lastOrderProducts) {
                        if (box.length < 4) add(product);
                      }
                    },
                    child: Text(tr('Recommander', 'اطلب مجدداً')),
                  ),
                ],
              ),
      ),
      sectionTitle(tr('Boutique', 'المتجر')),
      productGrid(products.where((p) => p.inStock).take(4).toList()),
    ],
  );

  Widget shopPage() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: searchField(onChanged: (v) => setState(() => query = v)),
      ),
      chipRow(
        ['Tout', ...categories(products)],
        category,
        (v) => setState(() => category = v),
        labels: {
          'Tout': 'الكل',
          'Huiles': 'زيوت',
          'Épices': 'توابل',
          'Douceurs': 'حلويات',
          'Artisanat': 'حرف',
        },
      ),
      chipRow(
        ['Toutes', ...regionColors.keys],
        region,
        (v) => setState(() => region = v),
        labels: {'Toutes': 'كل الجهات', ...arabicRegions},
      ),
      Expanded(
        child: filtered.isEmpty
            ? Center(
                child: Text(
                  tr('Aucun produit ne correspond.', 'لا توجد منتجات مطابقة.'),
                  style: TextStyle(color: muted),
                ),
              )
            : productGrid(filtered, scrollable: true),
      ),
    ],
  );

  Widget favoritesPage() {
    final list = products.where((p) => favorites.contains(p.id)).toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr('Favoris', 'المفضلة'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          Padding(
            padding: EdgeInsets.all(40),
            child: Text(
              tr(
                'Touche le cœur d’un produit pour le garder ici.',
                'اضغط على قلب المنتج للاحتفاظ به هنا.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
          ),
        productGrid(list),
      ],
    );
  }

  Widget passportPage() {
    final n = stamps.length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr('Mon passeport', 'جواز سفري'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$n / 7 ${tr('régions visitées', 'جهات تمت زيارتها')}',
                style: TextStyle(
                  color: ink,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: n / 7,
                  minHeight: 9,
                  color: turquoise,
                  backgroundColor: line,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.circle, size: 12, color: turquoise),
                  const SizedBox(width: 5),
                  Text(
                    tr('Visitées', 'تمت زيارتها'),
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.circle_outlined, size: 12, color: muted),
                  const SizedBox(width: 5),
                  Text(
                    tr('À visiter', 'لم تُزر بعد'),
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.9,
          children: regionColors.keys.map(passportStamp).toList(),
        ),
      ],
    );
  }

  Widget passportStamp(String regionName) {
    final visited = stamps.containsKey(regionName);
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: visited ? surface : soft,
        border: Border.all(
          color: visited ? regionColors[regionName]! : line,
          width: visited ? 3 : 2,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (visited)
            ClipOval(
              child: Image.asset(
                regionPhotos[regionName]!,
                width: 38,
                height: 38,
                fit: BoxFit.cover,
              ),
            )
          else
            Text(
              '?',
              style: TextStyle(
                color: muted,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            isArabic ? arabicRegions[regionName]! : regionName,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: visited ? regionColors[regionName] : muted,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (visited)
            Text(
              stamps[regionName]!,
              style: TextStyle(color: muted, fontSize: 9),
            ),
        ],
      ),
    );
  }

  Widget boxPage() {
    final total = box.fold<double>(0, (sum, product) => sum + product.price);
    final full = box.length == 4;
    final discount = full ? total * .15 : 0.0;
    final shipping = total - discount >= 100 ? 0.0 : (box.isEmpty ? 0.0 : 7.0);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      children: [
        Text(
          tr('Ton coffret', 'صندوقك'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(
          tr(
            'Quatre produits, et −15 % sur le tout.',
            'أربعة منتجات وخصم 15٪ على المجموع.',
          ),
          style: TextStyle(color: muted),
        ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            children: [
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: List.generate(
                  4,
                  (i) => InkWell(
                    onTap: () => setState(() {
                      if (sending) return;
                      if (i < box.length) {
                        record('remove', box.removeAt(i).id);
                      } else {
                        page = 1;
                      }
                    }),
                    child: Container(
                      decoration: BoxDecoration(
                        color: i < box.length ? surface : null,
                        border: Border.all(
                          color: turquoise.withValues(alpha: .5),
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: i < box.length
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: productPhoto(
                                  box[i].photo,
                                  width: 110,
                                  height: 64,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Text(
                                '+',
                                style: TextStyle(
                                  fontSize: 26,
                                  color: turquoise,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              if (box.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: double.infinity,
                            height: 14,
                            child: ColoredBox(color: ribbonColors[ribbon]),
                          ),
                        ),
                        Positioned.fill(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Expanded(child: SizedBox()),
                              SizedBox(
                                width: 14,
                                child: ColoredBox(color: ribbonColors[ribbon]),
                              ),
                              const Expanded(child: SizedBox()),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (box.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                Text(
                  tr(
                    'Ton coffret est vide. Choisis un premier produit.',
                    'صندوقك فارغ. اختر أول منتج.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted),
                ),
                TextButton(
                  onPressed: () => setState(() => page = 1),
                  child: Text(tr('Boutique', 'المتجر')),
                ),
              ],
            ),
          ),
        if (box.isNotEmpty) ...[
          Text(
            tr('Couleur du ruban', 'لون الشريط'),
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Row(
            children: List.generate(
              ribbonColors.length,
              (i) => Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  onTap: () => setState(() => ribbon = i),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: ribbonColors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ribbon == i ? ink : line,
                        width: ribbon == i ? 3 : 1,
                      ),
                    ),
                    child: ribbon == i
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                ),
              ),
            ),
          ),
          Text(
            '${tr('Couleur choisie', 'اللون المختار')} : ${[tr('Rouge', 'أحمر'), tr('Bleu', 'أزرق'), tr('Jaune', 'أصفر'), tr('Vert', 'أخضر')][ribbon]}',
            style: TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('Pour qui ?', 'لمن؟'),
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          TextField(
            decoration: InputDecoration(
              hintText: tr('Prénom du destinataire', 'اسم المستلم'),
              filled: true,
              fillColor: soft,
              border: InputBorder.none,
            ),
            onChanged: (v) => setState(() => recipient = v),
          ),
          const SizedBox(height: 12),
          Text(
            tr('De la part de', 'من طرف'),
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          TextField(
            decoration: InputDecoration(
              hintText: tr('Ton nom', 'اسمك'),
              filled: true,
              fillColor: soft,
              border: InputBorder.none,
            ),
            onChanged: (v) => setState(() => senderName = v),
          ),
          const SizedBox(height: 12),
          Text(
            tr('Ton petit mot', 'رسالتك'),
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          TextField(
            maxLines: 3,
            decoration: InputDecoration(
              hintText: tr(
                'Écris ce que tu veux lui dire…',
                'اكتب ما تريد قوله...',
              ),
              filled: true,
              fillColor: soft,
              border: InputBorder.none,
            ),
            onChanged: (v) => setState(() => note = v),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF7),
              border: Border(
                top: BorderSide(color: ribbonColors[ribbon], width: 5),
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x22000000), blurRadius: 12),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 8,
                  child: Container(color: ribbonColors[ribbon]),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Text(
                    '${recipient.isEmpty ? '' : '$recipient,\n'}${note.isEmpty ? '…' : note}\n\n${senderName.isEmpty ? tr('De la part de toi', 'من طرفك') : '${tr('De la part de', 'من طرف')} $senderName'}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
          priceRow(tr('Sous-total', 'المجموع الفرعي'), total),
          if (full)
            priceRow(tr('Remise coffret −15 %', 'خصم الصندوق 15٪'), -discount),
          priceRow(tr('Livraison', 'التوصيل'), shipping),
          const Divider(),
          priceRow(tr('Total', 'المجموع'), total - discount + shipping),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: sending ? null : sendBox,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF4A23A),
              foregroundColor: sea,
              padding: const EdgeInsets.all(15),
            ),
            child: Text(tr('Envoyer le coffret', 'أرسل الصندوق')),
          ),
        ],
      ],
    );
  }

  Widget priceRow(String label, double price) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(
          '${price < 0 ? '−' : ''}${(price.abs()).toStringAsFixed(2).replaceAll('.', ',')} DT',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
  Widget searchField({
    required ValueChanged<String> onChanged,
    VoidCallback? onTap,
  }) => TextField(
    controller: searchController,
    onTap: onTap,
    onSubmitted: (_) => setState(() => page = 1),
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: tr('Chercher un produit ou une région', 'ابحث عن منتج أو جهة'),
      prefixIcon: Icon(Icons.search, color: muted),
      suffixIcon: query.isEmpty
          ? null
          : IconButton(
              tooltip: tr('Effacer', 'مسح'),
              onPressed: () {
                searchController.clear();
                setState(() => query = '');
              },
              icon: Icon(Icons.close, color: muted),
            ),
      filled: true,
      fillColor: soft,
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
  Widget sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(
      title,
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ink),
    ),
  );
  Widget chipRow(
    List<String> values,
    String selectedValue,
    ValueChanged<String> onTap, {
    Map<String, String> labels = const {},
  }) => SizedBox(
    height: 50,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      children: values
          .map(
            (v) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(isArabic ? labels[v] ?? v : v),
                selected: selectedValue == v,
                onSelected: (_) => onTap(v),
                selectedColor: sea,
                labelStyle: TextStyle(
                  color: selectedValue == v ? Colors.white : ink,
                ),
              ),
            ),
          )
          .toList(),
    ),
  );
  Widget productGrid(List<Product> list, {bool scrollable = false}) =>
      GridView.builder(
        shrinkWrap: !scrollable,
        physics: scrollable
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: list.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: .67,
        ),
        itemBuilder: (context, i) => productCard(list[i]),
      );

  Widget recommendationRow(List<Recommendation> list) => SizedBox(
    height: 160,
    child: list.isEmpty
        ? Center(
            child: Text(
              tr('Tu as déjà tout découvert !', 'لقد اكتشفت كل شيء!'),
              style: TextStyle(color: muted),
            ),
          )
        : ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final r in list)
                RecommendationCard(
                  recommendation: r,
                  isArabic: isArabic,
                  onTap: () => showProduct(r.product),
                ),
            ],
          ),
  );

  void showProduct(Product product) {
    if (current(product.id) == null) return;
    record('view', product.id);
    setState(() => viewed.add(product.id));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ListenableBuilder(
          listenable: sync,
          builder: (context, _) {
            final p = current(product.id);
            if (p == null) {
              return Scaffold(
                appBar: AppBar(),
                body: Center(
                  child: Text(tr('Produit indisponible.', 'المنتج غير متوفر.')),
                ),
              );
            }
            return ProductDetailScreen(
              product: p,
              isFavorite: favorites.contains(p.id),
              onFavorite: () => toggleFavorite(p.id),
              onAddToBox: () => add(p),
              isArabic: isArabic,
              similar: recommender.similarTo(p),
              onOpenProduct: showProduct,
            );
          },
        ),
      ),
    );
  }

  Widget productCard(Product p) {
    final quantity = box.where((item) => item.id == p.id).length;
    return ProductTile(
      product: p,
      onTap: () => showProduct(p),
      title: isArabic ? p.titleAr : p.title,
      region: isArabic ? arabicRegions[p.region] : p.region,
      isFavorite: favorites.contains(p.id),
      onFavorite: () => toggleFavorite(p.id),
      onAdd: p.inStock ? () => add(p) : null,
      addLabel: quantity == 0
          ? tr('Ajouter', 'أضف')
          : '$quantity ${tr('dans le coffret', 'في الصندوق')}',
      stockLabel: p.inStock ? null : tr('Rupture de stock', 'نفد المخزون'),
      starSize: 12,
    );
  }
}
