import 'dart:math';
import 'package:flutter/material.dart';
import '../config/theme.dart';

class LogoPreview extends StatelessWidget {
  const LogoPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final secondaryColor = Theme.of(context).colorScheme.secondary;

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: secondaryColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          'CN',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 40,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class NetworkCirclePainter extends CustomPainter {
  final Color color;

  NetworkCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw circle
    canvas.drawCircle(center, radius, paint);

    // Draw connection points
    const int points = 12;
    for (var i = 0; i < points; i++) {
      final angle = (i * 2 * pi) / points;
      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);
      canvas.drawCircle(Offset(x, y), 4, paint);
    }

    // Draw connections
    for (var i = 0; i < points; i++) {
      final angle1 = (i * 2 * pi) / points;
      final angle2 = ((i + 3) * 2 * pi) / points;
      final x1 = center.dx + radius * cos(angle1);
      final y1 = center.dy + radius * sin(angle1);
      final x2 = center.dx + radius * cos(angle2);
      final y2 = center.dy + radius * sin(angle2);
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class StarPersonPainter extends CustomPainter {
  final Color color;

  StarPersonPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw star
    final path = Path();
    const int points = 5;
    for (var i = 0; i < points * 2; i++) {
      final angle = (i * pi) / points;
      final r = i % 2 == 0 ? radius : radius * 0.4;
      final x = center.dx + r * cos(angle);
      final y = center.dy + r * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
