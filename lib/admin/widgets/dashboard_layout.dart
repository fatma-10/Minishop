import 'package:flutter/material.dart';

import 'dashboard_card.dart';

Widget dashboardColumn(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: 18,
  children: children,
);
Widget dashboardPair(Widget left, Widget right) => LayoutBuilder(
  builder: (_, constraints) => constraints.maxWidth < 710
      ? dashboardColumn([left, right])
      : IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              Expanded(child: left),
              Expanded(child: right),
            ],
          ),
        ),
);
Widget kpiCards(List<Widget> items) => LayoutBuilder(
  builder: (_, constraints) {
    int columns = 1;
    if (constraints.maxWidth >= items.length * 175) {
      columns = items.length;
    } else if (constraints.maxWidth >= 570) {
      columns = 3;
    } else if (constraints.maxWidth >= 310) {
      columns = 2;
    }
    final cardWidth = ((constraints.maxWidth - 12 * (columns - 1)) / columns)
        .floorToDouble();
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final item in items)
          SizedBox(
            width: items.length % columns == 1 && item == items.last
                ? constraints.maxWidth
                : cardWidth,
            child: item,
          ),
      ],
    );
  },
);
Widget panel(String title, List<Widget> children) => DashboardCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      Text(title, style: heading),
      ...children,
    ],
  ),
);

Widget bars(
  String title,
  Iterable<MapEntry<String, int>> entries, {
  Color color = blue,
  String? note,
  String unit = 'unités',
}) {
  return panel(title, [
    if (note != null)
      Text(note, style: const TextStyle(color: muted, fontSize: 13)),
    ...barRows(entries, color, unit),
  ]);
}

List<Widget> barRows(
  Iterable<MapEntry<String, int>> entries,
  Color color,
  String unit,
) {
  int largest = 0;
  for (final entry in entries) {
    if (entry.value > largest) largest = entry.value;
  }
  return [
    if (entries.isEmpty) const Text('Aucune donnée disponible.'),
    for (final entry in entries)
      Tooltip(
        message:
            '${entry.key} · ${entry.value} ${entry.value == 1 ? unit.substring(0, unit.length - 1) : unit}',
        child: Column(
          spacing: 6,
          children: [
            Row(
              children: [
                Expanded(child: Text(entry.key)),
                Text(
                  '${entry.value}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
              ],
            ),
            LinearProgressIndicator(
              semanticsLabel: '${entry.key} · ${entry.value} $unit',
              value: largest == 0 ? 0 : entry.value / largest,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor: const Color(0xFFEDF1F5),
            ),
          ],
        ),
      ),
  ];
}
