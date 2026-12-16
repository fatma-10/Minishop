import 'package:flutter/material.dart';

const navy = Color(0xFF102D36);
const ink = Color(0xFF162E39);
const blue = Color(0xFF3C68AD);
const violet = Color(0xFF7255AC);
const amber = Color(0xFFAC6809);
const categoryColors = [teal, blue, violet, Color(0xFFAB6242)];
const teal = Color(0xFF087970);
const muted = Color(0xFF506772);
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E9E8)),
      ),
      child: child,
    );
  }
}
