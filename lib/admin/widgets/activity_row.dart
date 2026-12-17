import 'package:flutter/material.dart';

import 'dashboard_card.dart';

class ActivityRow extends StatelessWidget {
  final Map<String, dynamic> event;
  const ActivityRow({super.key, required this.event});

  String eventTime(DateTime? date) {
    if (date == null) return 'Date indisponible';
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} à ${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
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
              Text(
                eventTime(date),
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
