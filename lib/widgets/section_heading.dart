import 'package:material_ui/material_ui.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading(
      {super.key, required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowSpacing: 4,
        spacing: 8,
        children: [
          Semantics(
              header: true,
              child:
                  Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(child: Text(actionLabel!)),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ]),
            ),
        ],
      );
}
