import 'package:flutter/material.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(const PlanerApp());
}

// Geriye dönük test ve referans uyumluluğu için takma ad
typedef DersTakipApp = PlanerApp;

class NoStretchScrollBehavior extends MaterialScrollBehavior {
  const NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Android varsayılan overscroll esneme (StretchingOverscrollIndicator) efektini devre dışı bırakır
    return child;
  }
}

class PlanerApp extends StatelessWidget {
  const PlanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Planer',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const NoStretchScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
        ),
      ),
      home: const MainScreen(),
    );
  }
}
