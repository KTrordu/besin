import 'package:flutter/material.dart';

/// How wide something [width] wide has to be for the font size in use. Android
/// scales small text more than large text, so `TextScaler.scale` is only right
/// for font sizes.
double widthForFont(BuildContext context, double width) =>
    width * MediaQuery.textScalerOf(context).scale(12) / 12;

/// Form fields next to each other, or below each other when one would get less
/// than [minWidth], which grows with the font.
class FieldRow extends StatelessWidget {
  const FieldRow({super.key, this.minWidth = 90, required this.children});

  final double minWidth;
  final List<Widget> children;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room =
          (constraints.maxWidth - _gap * (children.length - 1)) /
          children.length;
      final fits = room >= widthForFont(context, minWidth);
      return Flex(
        direction: fits ? Axis.horizontal : Axis.vertical,
        mainAxisSize: fits ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _gap,
        children: [
          for (final child in children) fits ? Expanded(child: child) : child,
        ],
      );
    },
  );
}
