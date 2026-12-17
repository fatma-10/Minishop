import 'package:flutter/material.dart';

import 'dashboard_card.dart';

class AdminHeader extends StatelessWidget {
  final String title;
  final bool wide;
  final bool offline;
  final bool loading;

  const AdminHeader({
    super.key,
    required this.title,
    required this.wide,
    required this.offline,
    required this.loading,
  });

  String get status {
    if (offline) return 'Hors ligne';
    if (loading) return 'Connexion…';
    return 'Synchronisé';
  }

  @override
  Widget build(BuildContext context) {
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
              title,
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
              child: Text(status, style: const TextStyle(color: muted)),
            ),
        ],
      ),
    );
  }
}
