import 'package:flutter/material.dart';

class RatingStars extends StatelessWidget {
  final double? rating;
  final double size;
  const RatingStars({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final r = rating;
    if (r == null) {
      return Text('Pas encore noté', style: TextStyle(fontSize: size - 2));
    }

    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= r.round() ? Icons.star : Icons.star_border,
            color: Colors.amber,
            size: size,
          ),
        const SizedBox(width: 4),
        Text(
          r.toStringAsFixed(1),
          style: TextStyle(color: Colors.grey[600], fontSize: size - 2),
        ),
      ],
    );
  }
}
