import 'package:flutter/material.dart';

class TokenWidget extends StatelessWidget {
  final Color color;

  const TokenWidget({
    super.key,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // থ্রিডি গ্লসি লুক দেওয়ার জন্য গ্রেডিয়েন্ট ব্যবহার করা হয়েছে
          gradient: RadialGradient(
            colors: [
              Colors.white.withOpacity(0.9), // মাঝখানে চকচকে আলো (Highlight)
              color, // মূল গায়ের রঙ
              color.withOpacity(0.8), // নিচের দিকের গাঢ় অংশ
            ],
            center: const Alignment(-0.3, -0.3), // আলোর ডিরেকশন (Top-Left)
            radius: 0.85,
          ),
          border: Border.all(
            color: color.withOpacity(0.5),
            width: 1,
          ),
          // গুটিটি যেন বোর্ডের ওপর ভেসে থাকে তার জন্য থ্রিডি শ্যাডো ইফেক্ট
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 4,
              spreadRadius: 0.5,
              offset: const Offset(1.5, 2.5), // শ্যাডো একটু নিচে ও ডানে সরবে
            ),
            // ভেতরের ইনার শ্যাডো ইফেক্ট (বর্ডার হাইলাইট)
            BoxShadow(
              color: Colors.white.withOpacity(0.2),
              blurRadius: 1,
              offset: const Offset(-1, -1),
            ),
          ],
        ),
      ),
    );
  }
}
