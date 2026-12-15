import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

/// Flutter reports logical pixels, independent of the panel's pixel density.
double phoneGutter(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final width = size.width - MediaQuery.paddingOf(context).horizontal;
  return (width * 0.04).clamp(12.0, 20.0);
}

/// Place a badge or value below its heading if the row would crowd the text.
class ResponsivePair extends StatelessWidget {
  const ResponsivePair({
    super.key,
    required this.leading,
    required this.trailing,
    required this.minimumWidth,
    this.leadingWidth,
  });

  final Widget leading;
  final Widget trailing;
  final double minimumWidth;
  final double? leadingWidth;

  @override
  Widget build(BuildContext context) {
    final scale =
        math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14);
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < minimumWidth * scale) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [leading, trailing],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: leadingWidth == null
            ? [Expanded(child: leading), trailing]
            : [
                SizedBox(width: leadingWidth! * scale, child: leading),
                Expanded(child: trailing)
              ],
      );
    });
  }
}

/// Gives tiles a readable minimum width before wrapping to another row.
class ResponsiveTiles extends StatelessWidget {
  const ResponsiveTiles(
      {super.key, required this.children, this.minimumTileWidth = 124});

  final double minimumTileWidth;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (children.isEmpty) return const SizedBox.shrink();

        const spacing = 8.0;
        final minimumWidth = minimumTileWidth * math.max(1.0, textScale);
        final columns =
            ((constraints.maxWidth + spacing) / (minimumWidth + spacing))
                .floor()
                .clamp(1, children.length);
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < children.length; i++)
              SizedBox(
                width: i == children.length - 1 && i % columns == 0
                    ? constraints.maxWidth
                    : width,
                child: children[i],
              ),
          ],
        );
      },
    );
  }
}

/// Chooses columns from the grid viewport and reserves room for scaled text.
class ProductGridLayout extends SliverGridDelegate {
  const ProductGridLayout({
    required this.textScaler,
    required this.spacing,
    required this.baseHeight,
  });

  final TextScaler textScaler;
  final double spacing;
  final double baseHeight;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final scale = math.max(1.0, textScaler.scale(14) / 14);
    // A 320 dp viewport with 16 dp gutters and a 14 dp gap fits two 137 dp cards.
    final minimumWidth = 136 + (scale - 1) * 104;
    final columns =
        ((constraints.crossAxisExtent + spacing) / (minimumWidth + spacing))
            .floor()
            .clamp(1, 4);
    final tileWidth =
        (constraints.crossAxisExtent - spacing * (columns - 1)) / columns;
    final extraHeight = tileWidth < 156 * scale ? 36.0 : 0.0;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
      mainAxisExtent: baseHeight + extraHeight + (scale - 1) * 156,
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(ProductGridLayout oldDelegate) =>
      textScaler != oldDelegate.textScaler ||
      spacing != oldDelegate.spacing ||
      baseHeight != oldDelegate.baseHeight;
}

/// Align card controls in pairs, with any unpaired action spanning the row.
class CardActions extends StatelessWidget {
  const CardActions(
      {super.key, required this.children, this.minimumWidth = 150});

  final List<Widget> children;
  final double minimumWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final scale =
          math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14);
      final paired = constraints.maxWidth >= 2 * minimumWidth * scale + 8;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (var i = 0; i < children.length; i += paired ? 2 : 1)
            if (paired && i + 1 < children.length)
              IntrinsicHeight(
                child: Row(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: children[i]),
                    Expanded(child: children[i + 1]),
                  ],
                ),
              )
            else
              children[i],
        ],
      );
    });
  }
}

/// Keep a related set on one line. Allow horizontal scrolling when enlarged
/// text needs more room than the phone can provide.
class EqualWidthStrip extends StatelessWidget {
  const EqualWidthStrip(
      {super.key, required this.children, this.minimumWidth = 80});

  final List<Widget> children;
  final double minimumWidth;

  @override
  Widget build(BuildContext context) {
    final scale =
        math.max(1.0, MediaQuery.textScalerOf(context).scale(12) / 12);
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 8.0;
      final requiredWidth =
          minimumWidth * scale * children.length + gap * (children.length - 1);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(constraints.maxWidth, requiredWidth),
          child: IntrinsicHeight(
            child: Row(
              spacing: gap,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final child in children) Expanded(child: child),
              ],
            ),
          ),
        ),
      );
    });
  }
}
