import 'package:flutter/material.dart';
import 'package:tetris_flutter/game/tetris.dart';

void main() {
  runApp(const MyApp());
}

ThemeData buildTheme() => ThemeData(brightness: Brightness.dark).copyWith(
      scaffoldBackgroundColor: Colors.black,
      dividerColor: const Color(0xFF2F2F2F),
      dividerTheme: const DividerThemeData(thickness: 10),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Tetris',
        theme: buildTheme(),
        debugShowCheckedModeBanner: false,
        home: const Tetris(),
      );
}
