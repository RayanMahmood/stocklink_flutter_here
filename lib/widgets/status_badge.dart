import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A read-only status that can wrap without displacing the order number.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.color = AppTheme.blue});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                height: 1.25,
              )),
        ),
      );
}
