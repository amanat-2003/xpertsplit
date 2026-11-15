import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The XpertSplit logo mark: a balance scale shaped like an "X".
/// [color] paints one beam and pan; the other is always kesari.
class LogoMark extends StatelessWidget {
  const LogoMark({
    super.key,
    this.color = Colors.white,
    this.hole = AppPalette.navy,
    this.height = 28,
  });

  final Color color;

  /// Fill of the pivot dot; set to the background behind the mark.
  final Color hole;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Mark bounds are 160 x 141.5 design units.
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(height * 160 / 141.5, height),
        painter: _LogoMarkPainter(color, hole),
      ),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  _LogoMarkPainter(this.color, this.hole);

  final Color color;
  final Color hole;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw in the original 200-unit design space, shifted so the mark's
    // bounding box (20..180, 22..163.5) fills the canvas.
    canvas.scale(size.width / 160);
    canvas.translate(-20, -22);

    Paint fill(Color c) => Paint()..color = c;
    Paint beam(Color c) => Paint()
      ..color = c
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round;
    // Flat top, half-disc bowl; the extra 2 units match the design's stroke.
    void pan(double cx, Color c) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, 24), radius: 24),
        0,
        3.14159265,
        true,
        fill(c),
      );
      canvas.drawRRect(
        RRect.fromLTRBR(cx - 24, 22, cx + 24, 26, const Radius.circular(2)),
        fill(c),
      );
    }

    canvas.drawLine(const Offset(44, 46), const Offset(156, 156), beam(color));
    canvas.drawLine(
      const Offset(156, 46),
      const Offset(44, 156),
      beam(AppPalette.kesari),
    );
    pan(44, color);
    pan(156, AppPalette.kesari);
    canvas.drawCircle(const Offset(100, 101), 12.5, fill(color));
    canvas.drawCircle(const Offset(100, 101), 7.5, fill(hole));
  }

  @override
  bool shouldRepaint(_LogoMarkPainter old) =>
      old.color != color || old.hole != hole;
}
