import 'package:flutter/material.dart';
import 'package:online_ludo/screens/home_screen.dart'; // package স্টাইলে সঠিক পাথ যোগ করা হয়েছে

void main() {
  // ফ্লাটার ইঞ্জিন এবং বাইন্ডিং ইনিশিয়ালাইজ করা
  WidgetsFlutterBinding.ensureInitialized();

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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(), // অ্যাপ ওপেন হলে প্রথমে হোম স্ক্রিন দেখাবে
    );
  }
}
