
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const AirCareApp());
}

class AirCareApp extends StatelessWidget {
  const AirCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'AirCare',

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1685A5),
        ),
        fontFamily: 'Roboto',
      ),

      home: const HomeScreen(),
    );
  }
}