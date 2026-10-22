import 'package:flutter/material.dart';
import '../../../app/theme/app_tokens.dart';

/// Visual guidance only. Capture and normalization preserve the complete photo.
class MealCameraViewfinder extends CustomPainter {
  const MealCameraViewfinder({required this.frame});
  final Rect frame;
  @override
  void paint(Canvas canvas, Size size) {
    const radius = AppRadii.hero;
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(radius)));
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: .60));
    final corners = Path();
    final length = frame.shortestSide * .22;
    final r = radius.clamp(0.0, length);
    final l = frame.left, t = frame.top, b = frame.bottom, right = frame.right;
    corners.moveTo(l + length, t);
    corners.lineTo(l + r, t);
    corners.quadraticBezierTo(l, t, l, t + r);
    corners.lineTo(l, t + length);
    corners.moveTo(right - length, t);
    corners.lineTo(right - r, t);
    corners.quadraticBezierTo(right, t, right, t + r);
    corners.lineTo(right, t + length);
    corners.moveTo(l, b - length);
    corners.lineTo(l, b - r);
    corners.quadraticBezierTo(l, b, l + r, b);
    corners.lineTo(l + length, b);
    corners.moveTo(right, b - length);
    corners.lineTo(right, b - r);
    corners.quadraticBezierTo(right, b, right - r, b);
    corners.lineTo(right - length, b);
    canvas.drawPath(
      corners,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(MealCameraViewfinder oldDelegate) =>
      oldDelegate.frame != frame;
}
