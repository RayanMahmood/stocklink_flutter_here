import 'package:material_ui/material_ui.dart';

class StockLinkIconTile extends StatelessWidget {
  const StockLinkIconTile({
    super.key,
    this.icon,
    this.size = 40,
    this.iconSize,
    this.accent,
  });

  /// A null icon displays the StockLink exchange mark.
  final IconData? icon;
  final double size;
  final double? iconSize;
  final IconData? accent;

  @override
  Widget build(BuildContext context) {
    final glyphSize = iconSize ?? size * 0.57;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.26),
            color: icon == null ? null : const Color(0xFFE3F4F0),
            gradient: icon != null
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: [0, 0.66, 1],
                    colors: [
                      Color(0xFF006D69),
                      Color(0xFF14465A),
                      Color(0xFF102D46)
                    ],
                  ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (icon case final glyph?)
                Icon(glyph, size: glyphSize, color: const Color(0xFF006D69))
              else
                SizedBox.square(
                  dimension: glyphSize,
                  child: const CustomPaint(painter: _ExchangeMarkPainter()),
                ),
              if (accent case final detail?)
                Positioned(
                  right: size * 0.09,
                  bottom: size * 0.09,
                  child: Icon(detail,
                      size: size * 0.31, color: const Color(0xFF00766F)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExchangeMarkPainter extends CustomPainter {
  const _ExchangeMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final upper = Path()
      ..moveTo(55, 57)
      ..lineTo(30, 57)
      ..cubicTo(5, 57, 5, 22, 30, 22)
      ..lineTo(79, 22);
    final lower = Path()
      ..moveTo(48, 44)
      ..lineTo(69, 44)
      ..cubicTo(94, 44, 94, 80, 69, 80)
      ..lineTo(20, 80);
    final paint = Paint()
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF0FAFF), Color(0xFF24DFDF)],
        stops: [0, 0.46, 1],
      ).createShader(const Rect.fromLTWH(12, 0, 76, 100));
    canvas.drawPath(upper, paint);
    paint.shader = null;
    paint.color = const Color(0xFF20CCD1);
    canvas.drawPath(lower, paint);
    paint.style = PaintingStyle.fill;
    canvas.drawPath(
      Path()
        ..addPolygon(
            const [Offset(72, 6), Offset(94, 22), Offset(72, 38)], true),
      paint..color = const Color(0xFF24DFDF),
    );
    canvas.drawPath(
      Path()
        ..addPolygon(
            const [Offset(28, 64), Offset(6, 80), Offset(28, 96)], true),
      paint..color = const Color(0xFF20CCD1),
    );
  }

  @override
  bool shouldRepaint(_ExchangeMarkPainter oldDelegate) => false;
}

class StockLinkScreenTitle extends StatelessWidget {
  const StockLinkScreenTitle(this.title,
      {super.key, required this.icon, this.textColor});

  final String title;
  final IconData icon;
  final Color? textColor;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final showIcon = constraints.maxWidth >= 210 &&
            MediaQuery.textScalerOf(context).scale(18) <= 22;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              StockLinkIconTile(icon: icon, size: 32),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: textColor, height: 1.1)),
            ),
          ],
        );
      });
}
