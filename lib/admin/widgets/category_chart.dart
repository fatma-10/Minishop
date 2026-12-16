import 'package:flutter/material.dart';

import '../models/category_stats.dart';
import 'dashboard_card.dart';

class CategoryChart extends StatefulWidget {
  final List<CategoryStats> groups;
  const CategoryChart(this.groups, {super.key});

  @override
  State<CategoryChart> createState() => _CategoryChartState();
}

class _CategoryChartState extends State<CategoryChart> {
  bool showStock = false;

  int value(CategoryStats group) =>
      showStock ? group.stock : group.productCount;

  @override
  Widget build(BuildContext context) {
    final groups = List<CategoryStats>.of(widget.groups);
    groups.sort((a, b) => value(b).compareTo(value(a)));
    int total = 0;
    for (final group in groups) {
      total += value(group);
    }

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            showStock ? 'Stock by category' : 'Products by category',
            style: heading,
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Products')),
              ButtonSegment(value: true, label: Text('Stock')),
            ],
            showSelectedIcon: false,
            selected: {showStock},
            onSelectionChanged: (selection) =>
                setState(() => showStock = selection.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: teal,
              selectedForegroundColor: Colors.white,
              foregroundColor: muted,
              side: const BorderSide(color: Color(0xFFD6EAE6)),
            ),
          ),
          if (groups.isEmpty) const Text('No categories yet.'),
          for (final group in groups) bar(group, total),
        ],
      ),
    );
  }

  Widget bar(CategoryStats group, int total) {
    final count = value(group);
    final share = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.name,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '$count',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 10),
              Text(
                '${(share * 100).round()}%',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: share,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            color: const Color(0xFF159E91),
            backgroundColor: mint,
          ),
        ],
      ),
    );
  }
}
