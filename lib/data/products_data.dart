import 'package:flutter/material.dart';

export 'catalogue.dart';

const Map<String, Color> regionColors = {
  'Sfax': Color(0xFF2E78B7),
  'Nabeul': Color(0xFFD4452F),
  'Tozeur': Color(0xFFC28A14),
  'Béja': Color(0xFF4F8A3A),
  'Kairouan': Color(0xFF8A56A8),
  'Sousse': Color(0xFF1A9A94),
  'Zaghouan': Color(0xFFC24F7C),
};
const List<Color> ribbonColors = [
  Color(0xFFD4452F),
  Color(0xFF2E78B7),
  Color(0xFFE9A52B),
  Color(0xFF4F8A3A),
];

const Map<String, String> regionPhotos = {
  'Sfax': 'assets/regions/sfax.jpg',
  'Nabeul': 'assets/regions/nabeul.jpg',
  'Tozeur': 'assets/regions/tozeur.jpg',
  'Béja': 'assets/regions/beja.jpg',
  'Kairouan': 'assets/regions/kairouan.jpg',
  'Sousse': 'assets/regions/sousse.jpg',
  'Zaghouan': 'assets/regions/zaghouan.jpg',
};

const Map<String, String> arabicRegions = {
  'Sfax': 'صفاقس',
  'Nabeul': 'نابل',
  'Tozeur': 'توزر',
  'Béja': 'باجة',
  'Kairouan': 'القيروان',
  'Sousse': 'سوسة',
  'Zaghouan': 'زغوان',
};
