import 'package:flutter/material.dart';

class AppleLogo extends StatelessWidget {
  const AppleLogo({super.key, this.size = 20, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _ApplePainter(color),
    );
  }
}

class _ApplePainter extends CustomPainter {
  _ApplePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.50, h * 0.22)
      ..cubicTo(w * 0.42, h * 0.22, w * 0.36, h * 0.08, w * 0.50, h * 0.06)
      ..cubicTo(w * 0.64, h * 0.08, w * 0.58, h * 0.22, w * 0.50, h * 0.22)
      ..close();
    canvas.drawPath(path, paint);
    final body = Path()
      ..moveTo(w * 0.50, h * 0.26)
      ..cubicTo(w * 0.32, h * 0.26, w * 0.14, h * 0.40, w * 0.16, h * 0.66)
      ..cubicTo(w * 0.18, h * 0.90, w * 0.34, h * 1.02, w * 0.50, h * 0.90)
      ..cubicTo(w * 0.66, h * 1.02, w * 0.82, h * 0.90, w * 0.84, h * 0.66)
      ..cubicTo(w * 0.86, h * 0.40, w * 0.68, h * 0.26, w * 0.50, h * 0.26)
      ..close();
    canvas.drawPath(body, paint);
  }

  @override
  bool shouldRepaint(covariant _ApplePainter oldDelegate) =>
      oldDelegate.color != color;
}
