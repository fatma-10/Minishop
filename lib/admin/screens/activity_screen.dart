import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../utils/dashboard_stats.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/dashboard_layout.dart';
import '../data/activity_tracker.dart';

class ActivityScreen extends StatelessWidget {
  final List<Product> products;
  final ActivityTracker activity;
  final int favoriteCount;
  const ActivityScreen({
    super.key,
    required this.products,
    required this.activity,
    required this.favoriteCount,
  });

  Widget eventRow(Map<String, dynamic> event) {
    const actions = {
      'view': 'Consultation',
      'favorite': 'Ajout aux favoris',
      'unfavorite': 'Retrait des favoris',
      'add': 'Ajout au coffret',
      'remove': 'Retrait du coffret',
      'submit': 'Envoi simulé d’un coffret',
    };
    const icons = {
      'view': Icons.visibility_outlined,
      'favorite': Icons.favorite_outline,
      'unfavorite': Icons.heart_broken_outlined,
      'add': Icons.add_box_outlined,
      'remove': Icons.indeterminate_check_box_outlined,
      'submit': Icons.card_giftcard,
    };
    final type = event['type'];
    final date = DateTime.tryParse(event['date'] ?? '')?.toLocal();
    String time = 'Date indisponible';
    if (date != null) {
      final parts = date.toString();
      time =
          '${parts.substring(8, 10)}/${parts.substring(5, 7)}/${date.year} à ${parts.substring(11, 16)}';
    }
    return Row(
      spacing: 12,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: mint,
          child: Icon(icons[type] ?? Icons.history, color: teal, size: 17),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                actions[type] ?? 'Interaction',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (event['title'] != null) Text(event['title']),
              Text(time, style: const TextStyle(color: muted, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = {
      'favorite': 'Produits les plus ajoutés aux favoris',
      'view': 'Produits les plus consultés',
      'add': 'Produits les plus ajoutés aux coffrets',
    };
    final rankings = <Widget>[];
    final missing = <String>[];
    for (final type in titles.keys) {
      final entries = topProducts(products, activity.byProduct[type] ?? {});
      if (entries.length >= 2) {
        rankings.add(
          bars(titles[type]!, entries, unit: 'actions', color: violet),
        );
      } else {
        missing.add(titles[type]!);
      }
    }
    return dashboardColumn([
      dashboardPair(
        panel('Actions cumulées', [
          Row(
            children: [
              const Icon(Icons.favorite_outline, color: teal),
              const SizedBox(width: 8),
              Text(
                favoriteCount == 1
                    ? '1 favori actif'
                    : '$favoriteCount favoris actifs',
                style: heading,
              ),
            ],
          ),
          const Text(
            'Les favoris actifs correspondent à la liste actuelle. Les barres comptent les actions depuis le début du suivi.',
            style: TextStyle(color: muted),
          ),
          ...barRows(
            {
              'Consultations': activity.views,
              'Ajouts aux favoris': activity.favoritesAdded,
              'Retraits des favoris': activity.favoritesRemoved,
              'Ajouts aux coffrets': activity.productsAdded,
              'Retraits des coffrets': activity.productsRemoved,
              'Envois simulés de coffrets': activity.boxesSubmitted,
            }.entries,
            violet,
            'actions',
          ),
          const Text(
            'Les envois de coffrets ne constituent pas des ventes.',
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ]),
        panel('Activité récente', [
          if (activity.recent.isEmpty)
            const Text('Aucun événement horodaté disponible.'),
          for (final event in activity.recent.take(6)) eventRow(event),
        ]),
      ),
      const Text('Classements par produit', style: heading),
      const Text(
        'Seules les actions liées aux produits du catalogue sont comptées. Les anciens totaux ne sont pas toujours détaillés par produit.',
        style: TextStyle(color: muted),
      ),
      ...rankings,
      if (missing.isNotEmpty)
        panel('Données insuffisantes', [
          const Text(
            'Il faut au moins deux produits avec des actions enregistrées pour établir chaque classement.',
          ),
          for (final title in missing) Text('• $title'),
        ]),
    ]);
  }
}
