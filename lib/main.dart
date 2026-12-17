import 'package:flutter/material.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(const DersTakipApp());
}

class DersTakipApp extends StatelessWidget {
  const DersTakipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DersTakip',
      debugShowCheckedModeBanner: false,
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
