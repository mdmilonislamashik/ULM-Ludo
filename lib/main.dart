import 'package:flutter/material.dart';
import 'screens/home_screen.dart'; // 👈 নতুন হোম স্ক্রিন ইমপোর্ট করুন

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Online Ludo Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const HomeScreen(), // 👈 এখানে HomeScreen() সেট করে দিন
    );
  }
}
