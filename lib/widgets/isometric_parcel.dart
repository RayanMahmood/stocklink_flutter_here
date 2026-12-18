import 'package:material_ui/material_ui.dart';

/// Decorative isometric parcel for dashboard headers.
class IsometricParcel extends StatelessWidget {
  const IsometricParcel({super.key});

  @override
  Widget build(BuildContext context) {
    const parcel = ExcludeSemantics(
      child: SizedBox(
        width: 100,
        height: 96,
        child: CustomPaint(painter: _ParcelPainter()),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return parcel;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      child: parcel,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - progress)),
          child: child,
        ),
      ),
    );
  }
}

class _ParcelPainter extends CustomPainter {
  const _ParcelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 96);
    canvas.drawOval(
      const Rect.fromLTWH(8, 66, 88, 22),
      Paint()
        ..color = const Color(0x70122548)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    void face(List<Offset> points, Color light, Color shade) {
      final shape = Path()..addPolygon(points, true);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, shade],
        ).createShader(shape.getBounds());
      canvas.drawPath(shape, paint);
    }

    const left = Offset(10, 30);
    const back = Offset(48, 10);
    const right = Offset(91, 30);
    const front = Offset(53, 51);
    const bottom = Offset(53, 83);
    face([left, front, bottom, const Offset(10, 61)], const Color(0xFF4CD6C0),
        const Color(0xFF0B958C));
    face([front, right, const Offset(91, 61), bottom], const Color(0xFF22ADAB),
        const Color(0xFF056269));
    face([left, back, right, front], const Color(0xFFE2FFFA),
        const Color(0xFF74DCD2));

    // Packing tape follows the top and front planes of the parcel.
    face(
      const [Offset(25, 22), Offset(34, 17), Offset(77, 38), Offset(68, 43)],
      const Color(0xFFF0FAFF),
      const Color(0xFFB6FEF0),
    );
    face(
      const [Offset(68, 43), Offset(77, 38), Offset(77, 68), Offset(68, 73)],
      const Color(0xFFB6FEF0),
      const Color(0xFF67CBC3),
    );
    canvas.drawLine(
      left,
      front,
      Paint()
        ..color = const Color(0xA0FFFFFF)
        ..strokeWidth = 0.9,
    );
  }

  @override
  bool shouldRepaint(_ParcelPainter oldDelegate) => false;
}
