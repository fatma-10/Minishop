import 'package:flutter/material.dart';

import 'dashboard_card.dart';

class KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Object value;
  final Color color;
  final bool highlight;

  const KpiCard(
    this.icon,
    this.label,
    this.value, {
    super.key,
    this.color = teal,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: highlight ? navy : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? navy : const Color(0xFFE0E9E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: highlight ? Colors.white : ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              CircleAvatar(
                radius: 17,
                backgroundColor: color.withValues(alpha: .10),
                child: Icon(icon, color: color, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 38,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                height: 1.3,
                color: highlight ? Colors.white : muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
