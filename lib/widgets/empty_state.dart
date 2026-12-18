import 'package:material_ui/material_ui.dart';

import 'stocklink_icon_tile.dart';

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.message,
      this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _RaisedIcon(icon: icon),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.5,
                        )),
                if (action != null) ...[const SizedBox(height: 18), action!],
              ])),
        ),
      );
}

class _RaisedIcon extends StatelessWidget {
  const _RaisedIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final badge = ExcludeSemantics(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: -0.16,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          StockLinkIconTile(icon: icon, size: 57),
        ],
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return badge;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.88, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: badge,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
    );
  }
}
