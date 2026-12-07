import 'package:flutter/widgets.dart';

/// Cards side by side when there is room, like the Admin's lists: one column
/// on phones, then two or three as the page gets wider. In one column it is
/// a plain list, exactly as on phones.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    required this.spacing,
    this.minItemWidth = 360,
    this.maxColumns = 3,
  });

  final List<Widget> children;

  /// The space between cards, across and down.
  final double spacing;

  /// No card gets narrower than this.
  final double minItemWidth;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final int columns = ((width + spacing) / (minItemWidth + spacing))
            .floor()
            .clamp(1, maxColumns);
        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing,
            children: children,
          );
        }
        final double itemWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final Widget child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
