import 'package:flutter/material.dart';
import 'package:luckey_spinner/screens/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lucky Spinner Wheel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF0F4FF),
        fontFamily: 'Arial',
        colorScheme: ColorScheme.light(
          primary: const Color(0xFFFF6B9D),
          secondary: const Color(0xFF00D4FF),
          tertiary: const Color(0xFFFFC837),
          background: const Color(0xFFF0F4FF),
          surface: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        fontFamily: 'Arial',
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFFFF6B9D),
          secondary: const Color(0xFF00D4FF),
          tertiary: const Color(0xFFFFC837),
          background: const Color(0xFF1A1A2E),
          surface: const Color(0xFF16213E),
        ),
      ),
      themeMode: ThemeMode.light,
      home: const SplashScreen(),
    );
  }
}
