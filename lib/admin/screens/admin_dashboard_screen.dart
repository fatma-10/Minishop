import 'package:flutter/material.dart';

import '../../services/shop_sync.dart';
import '../utils/admin_labels.dart';
import '../widgets/dashboard_card.dart';
import 'activity_screen.dart';
import 'inventory_screen.dart';
import 'overview_screen.dart';
import 'product_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  // Menus and dialogs inherit the language of their Navigator.
  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      delegates: const [AdminLabelsDelegate()],
      child: Navigator(
        onGenerateRoute: (settings) => MaterialPageRoute(
          settings: settings,
          builder: (_) => const _Dashboard(),
        ),
      ),
    );
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard();
  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final sync = ShopSync();
  int section = 0;
  static const titles = [
    "Vue d'ensemble",
    'Gestion du stock',
    'Clients et activité',
    'Produits',
  ];
  static const icons = [
    Icons.space_dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.people_outline,
    Icons.sell_outlined,
  ];

  @override
  void initState() {
    super.initState();
    sync.addListener(refresh);
    sync.offline.addListener(refresh);
    sync.activity.addListener(refreshActivity);
    sync.start();
  }

  @override
  void dispose() {
    sync.dispose();
    super.dispose();
  }

  Widget navigation(bool drawer) => Material(
    color: navy,
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 28),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 4, 0, 36),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_rounded,
                  color: Color(0xFF62DDC3),
                  size: 30,
                ),
                SizedBox(width: 10),
                Text(
                  'MiniShop',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < titles.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                selected: i == section,
                selectedTileColor: const Color(0xFF294C55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textColor: const Color(0xFFCDDCDE),
                iconColor: const Color(0xFFCDDCDE),
                selectedColor: Colors.white,
                leading: Icon(icons[i], size: 20),
                horizontalTitleGap: 12,
                title: Text(
                  titles[i],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  if (drawer) Navigator.pop(context);
                  setState(() => section = i);
                },
              ),
            ),
        ],
      ),
    ),
  );

  void refresh() {
    setState(() {});
  }

  void refreshActivity() {
    if (section == 0 || section == 2) refresh();
  }

  Widget currentScreen() {
    switch (section) {
      case 0:
        return OverviewScreen(
          products: sync.products,
          activity: sync.activity.value,
        );
      case 1:
        return InventoryScreen(products: sync.products);
      case 2:
        return ActivityScreen(
          products: sync.products,
          activity: sync.activity.value,
          favoriteCount: sync.favorites.length,
        );
      default:
        return ProductManagementScreen(sync);
    }
  }

  Widget header(bool wide) {
    final offline = sync.offline.value;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: wide ? 26 : 14),
      child: Row(
        children: [
          if (!wide)
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Ouvrir le menu',
                icon: const Icon(Icons.menu_rounded),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          Expanded(
            child: Text(
              titles[section],
              style: TextStyle(
                fontSize: wide ? 30 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -.7,
                color: navy,
              ),
            ),
          ),
          Icon(
            offline ? Icons.cloud_off_outlined : Icons.circle,
            size: offline ? 20 : 9,
            color: offline ? coral : teal,
          ),
          if (wide)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                offline
                    ? 'Hors ligne'
                    : sync.catalogRevision < 0
                    ? 'Connexion…'
                    : 'Synchronisé',
                style: const TextStyle(color: muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget content(bool wide) {
    if (sync.catalogRevision < 0) {
      return Column(
        children: [
          header(wide),
          Expanded(
            child: Center(
              child: Text(
                sync.offline.value
                    ? 'Données indisponibles. Reconnexion en cours…'
                    : 'Chargement des données…',
              ),
            ),
          ),
        ],
      );
    }
    Widget page = currentScreen();
    // Products already has a scrollable list.
    if (section != 3) {
      page = SingleChildScrollView(
        key: ValueKey(section),
        padding: const EdgeInsets.only(bottom: 32),
        child: page,
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: wide ? 28 : 14),
          child: Column(
            children: [
              header(wide),
              if (sync.offline.value && sync.catalogRevision >= 0)
                const Text(
                  'Serveur indisponible. Les dernières données reçues restent affichées.',
                  style: TextStyle(color: coral),
                ),
              Expanded(child: page),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 880;
    return Theme(
      data: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: teal,
          surface: Colors.white,
          onSurface: ink,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F9),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE4EBEA),
          space: 1,
        ),
      ),
      child: Title(
        title: 'MiniShop · Administration',
        color: navy,
        child: Scaffold(
          drawer: wide ? null : Drawer(child: navigation(true)),
          body: SafeArea(
            child: Row(
              children: [
                if (wide) SizedBox(width: 240, child: navigation(false)),

                Expanded(child: content(wide)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
