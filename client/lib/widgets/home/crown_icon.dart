import 'package:flutter/widgets.dart';

/// 王冠。Material Icons に無いので描く。
class CrownIcon extends StatelessWidget {
  const CrownIcon({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _CrownPainter(color));
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = color;
    final crown = Path()
      ..moveTo(w * .14, h * .74)
      ..lineTo(w * .08, h * .3)
      ..lineTo(w * .32, h * .5)
      ..lineTo(w * .5, h * .18)
      ..lineTo(w * .68, h * .5)
      ..lineTo(w * .92, h * .3)
      ..lineTo(w * .86, h * .74)
      ..close();
    canvas
      ..drawPath(crown, paint)
      ..drawRRect(
        RRect.fromLTRBR(
          w * .14,
          h * .78,
          w * .86,
          h * .88,
          Radius.circular(w * .03),
        ),
        paint,
      );
  }

  @override
  bool shouldRepaint(_CrownPainter old) => old.color != color;
}
