import 'package:flutter/material.dart';

import 'screens/catalog_page.dart';

void main() {
  runApp(const RuangBelanjaApp());
}

class RuangBelanjaApp extends StatelessWidget {
  const RuangBelanjaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF18332F);
    return MaterialApp(
      title: 'RuangBelanja',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F7F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF167C68),
          primary: const Color(0xFF167C68),
          secondary: const Color(0xFFE7764A),
          surface: const Color(0xFFF7F7F2),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F7F2),
          foregroundColor: ink,
          elevation: 0,
          centerTitle: false,
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: ink,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.08,
          ),
          titleMedium: TextStyle(
            color: ink,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          bodyMedium: TextStyle(color: Color(0xFF68716D), height: 1.45),
        ),
      ),
      home: const CatalogPage(),
    );
  }
}
