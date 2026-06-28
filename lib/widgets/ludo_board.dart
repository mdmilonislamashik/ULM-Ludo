import 'package:flutter/material.dart';
import 'token_widget.dart';

class LudoBoard extends StatelessWidget {
  final int tokenPosition;

  const LudoBoard({
    super.key,
    required this.tokenPosition,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0, // বোর্ডটি সবসময় নিখুঁত স্কয়ার শেপে থাকবে
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black, width: 3),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 225,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 15,
          ),
          itemBuilder: (context, index) {
            int row = index ~/ 15;
            int col = index % 15;

            Color color = Colors.white;

            // রেড হোম (টপ-লেফট)
            if (row < 6 && col < 6) {
              color = Colors.red.shade400;
            }
            // গ্রিন হোম (টপ-রাইট)
            else if (row < 6 && col > 8) {
              color = Colors.green.shade400;
            }
            // ব্লু হোম (বটম-লেফট)
            else if (row > 8 && col < 6) {
              color = Colors.blue.shade400;
            }
            // ইয়েলো হোম (বটম-রাইট)
            else if (row > 8 && col > 8) {
              color = Colors.yellow.shade400;
            }
            // সেন্টার বা হোম ট্রায়াঙ্গেল এরিয়া
            else if (row >= 6 && row <= 8 && col >= 6 && col <= 8) {
              color = Colors.orange.shade200;
            }
            // স্পেসিফিক রানার পাথ ও সেফ জোন কালারিং
            else if (row == 7 && col > 0 && col < 6) {
              color = Colors.red.shade200; // রেড হোম পাথ
            } else if (row == 7 && col > 8 && col < 14) {
              color = Colors.yellow.shade200; // ইয়েলো হোম পাথ
            } else if (col == 7 && row > 0 && row < 6) {
              color = Colors.green.shade200; // গ্রিন হোম পাথ
            } else if (col == 7 && row > 8 && row < 14) {
              color = Colors.blue.shade200; // ব্লু হোম পাথ
            }

            return Container(
              margin: const EdgeInsets.all(0.5),
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: Colors.grey.shade300, width: 0.5),
              ),
              child: index == tokenPosition
                  ? const TokenWidget(
                      color: Colors.red) // রেড প্লেয়ারের টোকেন দেখাবে
                  : null,
            );
          },
        ),
      ),
    );
  }
}
