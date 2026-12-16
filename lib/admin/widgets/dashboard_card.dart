import 'package:flutter/material.dart';

const ink = Color(0xFF12373C);
const teal = Color(0xFF087970);
const muted = Color(0xFF526E71);
const coral = Color(0xFFBE4746);
const mint = Color(0xFFEBF7F4);
const heading = TextStyle(
  fontWeight: FontWeight.w700,
  fontSize: 17,
  color: ink,
);

class DashboardCard extends StatelessWidget {
  final Widget child;
  const DashboardCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A124943),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;

  const KpiCard(
    this.icon,
    this.label,
    this.value, {
    super.key,
    this.color = teal,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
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
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: ink,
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
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
