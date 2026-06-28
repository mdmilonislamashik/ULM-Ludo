import 'dart:math';
import 'package:flutter/material.dart';

class DiceWidget extends StatefulWidget {
  final bool isMyTurn;
  final Function(int diceValue) onDiceRolled;

  const DiceWidget(
      {super.key, required this.isMyTurn, required this.onDiceRolled});

  @override
  State<DiceWidget> createState() => _DiceWidgetState();
}

class _DiceWidgetState extends State<DiceWidget> {
  bool _isRolling = false;

  void _rollDice() async {
    if (!widget.isMyTurn || _isRolling) return;

    setState(() {
      _isRolling = true;
    });

    // ডাইস রোলের একটি অ্যানিমেশন ইফেক্ট ফিল দেওয়ার জন্য ছোট ডিলে
    await Future.delayed(const Duration(milliseconds: 500));

    int randomValue =
        Random().nextInt(6) + 1; // ১ থেকে ৬ এর মধ্যে র্যান্ডম ভ্যালু
    widget.onDiceRolled(randomValue);

    setState(() {
      _isRolling = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: widget.isMyTurn ? Colors.green : Colors.grey,
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      onPressed: widget.isMyTurn ? _rollDice : null,
      child: Text(
        _isRolling
            ? "🎲 রোল হচ্ছে..."
            : (widget.isMyTurn ? "দান চালুন 🎲" : "প্রতিপক্ষের টার্ন"),
        style: const TextStyle(
            fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}
