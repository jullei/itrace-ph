import 'dart:math';

import 'package:flutter/material.dart';

/// Text that wraps between words but never breaks inside one.
///
/// If its longest word is wider than the space, the text is scaled down
/// only as much as that word needs. Otherwise it follows the user's text
/// size as usual.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        double longest = 0;
        for (final word in text.split(RegExp(r'\s+'))) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: word, style: style),
            textScaler: scaler,
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          longest = max(longest, painter.width);
          painter.dispose();
        }

        final double room = constraints.maxWidth;
        final bool fits = longest <= room || room <= 0;
        final double fontSize = style.fontSize ?? 14;
        return Text(
          text,
          textAlign: textAlign,
          style: style,
          textScaler: fits
              ? scaler
              // The scale at which the longest word just fits.
              : TextScaler.linear(
                  scaler.scale(fontSize) / fontSize * room / longest,
                ),
        );
      },
    );
  }
}
