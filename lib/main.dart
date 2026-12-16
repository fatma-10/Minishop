import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool nightMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kunouz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1AA59F)),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0D4A57),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F2A31),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4FD0C9),
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F2A31),
          foregroundColor: Color(0xFF4FD0C9),
        ),
      ),
      themeMode: nightMode ? ThemeMode.dark : ThemeMode.light,
      home: HomeScreen(
        isNightMode: nightMode,
        onToggleNightMode: () => setState(() => nightMode = !nightMode),
      ),
    );
  }
}
