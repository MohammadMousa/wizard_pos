import 'package:flutter/material.dart';

/// The tear line above the totals of the receipt.
class DashedRule extends StatelessWidget {
  final Color color;
  const DashedRule({super.key, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 2,
        width: double.infinity,
        child: CustomPaint(painter: _DashPainter(color, null)),
      );
}

/// A dashed outline with rounded corners, for "add something" buttons.
class DashedBorder extends StatelessWidget {
  final Color color;
  final double radius;
  final Widget child;
  const DashedBorder(
      {super.key, required this.color, this.radius = 10, required this.child});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(foregroundPainter: _DashPainter(color, radius), child: child);
}

class _DashPainter extends CustomPainter {
  final Color color;

  /// null: one horizontal line.
  final double? radius;
  const _DashPainter(this.color, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final r = radius;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = r == null ? 2 : 1;
    final path = Path();
    if (r == null) {
      path
        ..moveTo(0, size.height / 2)
        ..lineTo(size.width, size.height / 2);
    } else {
      path.addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5), Radius.circular(r)));
    }
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 9) {
        canvas.drawPath(metric.extractPath(at, at + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.radius != radius;
}
