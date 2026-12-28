import 'dart:math';

import 'package:flutter/material.dart';

import 'palette.dart';

/// Power over time, charging above the zero line and discharging below it.
class PowerChart extends StatelessWidget {
  const PowerChart({super.key, required this.values, required this.capacity});

  final List<double> values;
  final int capacity;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _PowerPainter(List.of(values), capacity),
        size: Size.infinite,
      );
}

class _PowerPainter extends CustomPainter {
  _PowerPainter(this.values, this.capacity);

  final List<double> values;
  final int capacity;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    canvas.drawLine(
      Offset(0, middle),
      Offset(size.width, middle),
      Paint()..color = Palette.line,
    );
    if (values.length < 2) return;
    final peak = values.fold<double>(100, (m, v) => max(m, v.abs()));
    final step = size.width / (capacity - 1);
    final left = size.width - step * (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final point = Offset(left + i * step, middle - values[i] / peak * middle * .9);
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;
    final area = Path.from(path)
      ..lineTo(size.width, middle)
      ..lineTo(left, middle)
      ..close();
    void half(Rect clip, Color color) {
      canvas.save();
      canvas.clipRect(clip);
      canvas.drawPath(area, Paint()..color = color.withAlpha(36));
      canvas.drawPath(path, stroke..color = color);
      canvas.restore();
    }

    half(Rect.fromLTRB(0, 0, size.width, middle), Palette.charge);
    half(Rect.fromLTRB(0, middle, size.width, size.height), Palette.discharge);
  }

  @override
  bool shouldRepaint(_PowerPainter old) => true;
}
