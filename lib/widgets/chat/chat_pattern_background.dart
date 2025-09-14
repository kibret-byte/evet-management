import 'package:flutter/material.dart';
import 'dart:math';

class ChatPatternBackground extends StatelessWidget {
  final Widget child;
  const ChatPatternBackground({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PatternPainter(),
      child: child,
    );
  }
}

class _PatternPainter extends CustomPainter {
  static const Color _patternColor = Color(0xFFE0E0E0); // Very light gray

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(1234);
    final letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final textStyle = TextStyle(
      color: Colors.grey.withOpacity(0.10), // Very light gray
      fontSize: 40,
      fontWeight: FontWeight.w900, // Thicker
      letterSpacing: 2,
    );

    for (double y = 0; y < size.height; y += 48) {
      for (double x = 0; x < size.width; x += 48) {
        final letter = letters[random.nextInt(letters.length)];
        final textSpan = TextSpan(text: letter, style: textStyle);
        final textPainter = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
        )..layout();

        // Random rotation
        final angle = random.nextDouble() * pi * 2;
        canvas.save();
        canvas.translate(x + 20, y + 20);
        canvas.rotate(angle);
        textPainter.paint(canvas, Offset(-textPainter.width / 2, -textPainter.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
} 
