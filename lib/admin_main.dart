import 'package:flutter/material.dart';

import 'admin/screens/admin_dashboard_screen.dart';

void main() => runApp(
  const MaterialApp(
    title: 'MiniShop Admin',
    debugShowCheckedModeBanner: false,
    home: AdminDashboardScreen(),
  ),
);
