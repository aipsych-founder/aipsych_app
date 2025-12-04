// lib/main.dart
import 'package:flutter/material.dart';
import 'screens/chat_screen.dart';
import 'styles.dart';

void main() {
  runApp(const AIPsychApp());
}

class AIPsychApp extends StatelessWidget {
  const AIPsychApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AIPsych',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AIPColors.deepBackground,
        useMaterial3: true,
        textTheme: Theme.of(context).textTheme.apply(bodyColor: Colors.white),
      ),
      home: const ChatScreen(),
    );
  }
}
