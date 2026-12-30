import 'package:flutter/material.dart';

class HighlightColorDef {
  final String prefix; // '' = yellow, 'g:' = green, 'p:' = pink, 'b:' = blue
  final String labelMy;
  final Color lightBg;
  final Color darkBg;
  final Color dotColor;

  const HighlightColorDef({
    required this.prefix,
    required this.labelMy,
    required this.lightBg,
    required this.darkBg,
    required this.dotColor,
  });
}

const List<HighlightColorDef> kHighlightColors = [
  HighlightColorDef(
    prefix: '',
    labelMy: 'အဝါ',
    lightBg: Color(0xFFFEF08A),
    darkBg: Color(0xFF854D0E),
    dotColor: Color(0xFFEAB308),
  ),
  HighlightColorDef(
    prefix: 'g:',
    labelMy: 'အစိမ်း',
    lightBg: Color(0xFFBBF7D0),
    darkBg: Color(0xFF166534),
    dotColor: Color(0xFF22C55E),
  ),
  HighlightColorDef(
    prefix: 'p:',
    labelMy: 'ပန်းရောင်',
    lightBg: Color(0xFFFBCFE8),
    darkBg: Color(0xFF9D174D),
    dotColor: Color(0xFFEC4899),
  ),
  HighlightColorDef(
    prefix: 'b:',
    labelMy: 'အပြာ',
    lightBg: Color(0xFFBAE6FD),
    darkBg: Color(0xFF075985),
    dotColor: Color(0xFF0EA5E9),
  ),
];

/// Renders text with inline highlight markers:
/// ==yellow==, ==g:green==, ==p:pink==, ==b:blue==
class HighlightedSelectableText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const HighlightedSelectableText(
    this.text, {
    super.key,
    this.style,
  });

  static String stripMarkers(String raw) {
    return raw.replaceAllMapped(
      RegExp(r'==(?:[gpb]:)?(.*?)==', dotAll: true),
      (m) => m.group(1) ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseStyle = style ?? Theme.of(context).textTheme.bodyMedium;
    final regex = RegExp(r'==([gpb]:)?(.*?)==', dotAll: true);
    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      final prefix = match.group(1) ?? '';
      final content = match.group(2) ?? '';
      HighlightColorDef def = kHighlightColors.first;
      for (final c in kHighlightColors) {
        if (c.prefix == prefix) {
          def = c;
          break;
        }
      }
      spans.add(
        TextSpan(
          text: content,
          style: TextStyle(
            backgroundColor: isDark ? def.darkBg : def.lightBg,
            color: isDark ? Colors.white : const Color(0xFF111827),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return SelectableText.rich(
      TextSpan(style: baseStyle, children: spans),
    );
  }
}
