import 'package:flutter/material.dart';

class HighlightColorDef {
  final String prefix; // '' = yellow, 'g:' = green, 'p:' = pink, 'b:' = blue
  final String labelMy;
  final String emoji;
  final Color lightBg;
  final Color darkBg;
  final Color dotColor;

  const HighlightColorDef({
    required this.prefix,
    required this.labelMy,
    required this.emoji,
    required this.lightBg,
    required this.darkBg,
    required this.dotColor,
  });
}

const List<HighlightColorDef> kHighlightColors = [
  HighlightColorDef(
    prefix: '',
    labelMy: 'အဝါ',
    emoji: '🟡',
    lightBg: Color(0xFFFEF08A),
    darkBg: Color(0xFF854D0E),
    dotColor: Color(0xFFEAB308),
  ),
  HighlightColorDef(
    prefix: 'g:',
    labelMy: 'အစိမ်း',
    emoji: '🟢',
    lightBg: Color(0xFFBBF7D0),
    darkBg: Color(0xFF166534),
    dotColor: Color(0xFF22C55E),
  ),
  HighlightColorDef(
    prefix: 'p:',
    labelMy: 'ပန်းရောင်',
    emoji: '🩷',
    lightBg: Color(0xFFFBCFE8),
    darkBg: Color(0xFF9D174D),
    dotColor: Color(0xFFEC4899),
  ),
  HighlightColorDef(
    prefix: 'b:',
    labelMy: 'အပြာ',
    emoji: '🔵',
    lightBg: Color(0xFFBAE6FD),
    darkBg: Color(0xFF075985),
    dotColor: Color(0xFF0EA5E9),
  ),
];

class HighlightMatchItem {
  final int index;
  final String prefix;
  final String content;

  const HighlightMatchItem({
    required this.index,
    required this.prefix,
    required this.content,
  });
}

/// Renders text with inline highlight markers:
/// ==yellow==, ==g:green==, ==p:pink==, ==b:blue==
/// When [onTextChanged] is provided, users can long-press select text directly
/// on the reading screen to apply any highlight color or remove highlights.
class HighlightedSelectableText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final ValueChanged<String>? onTextChanged;

  const HighlightedSelectableText(
    this.text, {
    super.key,
    this.style,
    this.onTextChanged,
  });

  static final RegExp _markerRegex = RegExp(r'==([gpb]:)?(.*?)==', dotAll: true);

  static String stripMarkers(String raw) {
    return raw.replaceAllMapped(_markerRegex, (m) => m.group(2) ?? '');
  }

  static List<HighlightMatchItem> extractHighlights(String raw) {
    final items = <HighlightMatchItem>[];
    int idx = 0;
    for (final m in _markerRegex.allMatches(raw)) {
      items.add(HighlightMatchItem(
        index: idx++,
        prefix: m.group(1) ?? '',
        content: m.group(2) ?? '',
      ));
    }
    return items;
  }

  static String removeHighlightAt(String raw, int targetIndex) {
    int idx = 0;
    return raw.replaceAllMapped(_markerRegex, (m) {
      final current = idx++;
      if (current == targetIndex) return m.group(2) ?? '';
      return m.group(0) ?? '';
    });
  }

  static String applyHighlight(String raw, int selStart, int selEnd, String? colorPrefix) {
    final plainBuf = StringBuffer();
    final charColors = <String?>[];
    int lastEnd = 0;

    for (final m in _markerRegex.allMatches(raw)) {
      if (m.start > lastEnd) {
        final chunk = raw.substring(lastEnd, m.start);
        plainBuf.write(chunk);
        for (int i = 0; i < chunk.length; i++) {
          charColors.add(null);
        }
      }
      final prefix = m.group(1) ?? '';
      final content = m.group(2) ?? '';
      plainBuf.write(content);
      for (int i = 0; i < content.length; i++) {
        charColors.add(prefix);
      }
      lastEnd = m.end;
    }
    if (lastEnd < raw.length) {
      final tail = raw.substring(lastEnd);
      plainBuf.write(tail);
      for (int i = 0; i < tail.length; i++) {
        charColors.add(null);
      }
    }

    final plain = plainBuf.toString();
    if (plain.isEmpty) return raw;

    int s = selStart < selEnd ? selStart : selEnd;
    int e = selStart < selEnd ? selEnd : selStart;
    if (s < 0) s = 0;
    if (e > plain.length) e = plain.length;
    if (s >= e) return raw;

    for (int i = s; i < e; i++) {
      charColors[i] = colorPrefix;
    }

    final out = StringBuffer();
    int i = 0;
    while (i < plain.length) {
      final c = charColors[i];
      int j = i + 1;
      while (j < plain.length && charColors[j] == c) {
        j++;
      }
      final segment = plain.substring(i, j);
      if (c == null) {
        out.write(segment);
      } else {
        out.write('==$c$segment==');
      }
      i = j;
    }
    return out.toString();
  }

  static HighlightColorDef colorDefForPrefix(String prefix) {
    for (final c in kHighlightColors) {
      if (c.prefix == prefix) return c;
    }
    return kHighlightColors.first;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseStyle = style ?? Theme.of(context).textTheme.bodyMedium;
    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in _markerRegex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      final prefix = match.group(1) ?? '';
      final content = match.group(2) ?? '';
      final def = colorDefForPrefix(prefix);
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
      contextMenuBuilder: onTextChanged == null
          ? null
          : (BuildContext ctx, EditableTextState editableTextState) {
              final selection = editableTextState.textEditingValue.selection;
              final items = <ContextMenuButtonItem>[];
              if (selection.isValid && !selection.isCollapsed) {
                final start = selection.start;
                final end = selection.end;
                for (final c in kHighlightColors) {
                  items.add(
                    ContextMenuButtonItem(
                      label: '${c.emoji} ${c.labelMy}',
                      onPressed: () {
                        editableTextState.hideToolbar();
                        onTextChanged!(applyHighlight(text, start, end, c.prefix));
                      },
                    ),
                  );
                }
                items.add(
                  ContextMenuButtonItem(
                    label: '✕ ဖျက်',
                    onPressed: () {
                      editableTextState.hideToolbar();
                      onTextChanged!(applyHighlight(text, start, end, null));
                    },
                  ),
                );
              }
              items.addAll(editableTextState.contextMenuButtonItems);
              return AdaptiveTextSelectionToolbar.buttonItems(
                anchors: editableTextState.contextMenuAnchors,
                buttonItems: items,
              );
            },
    );
  }
}
