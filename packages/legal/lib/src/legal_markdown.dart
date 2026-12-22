import 'package:flutter/material.dart';

/// The markdown the legal documents use, drawn without a markdown package:
/// `#`..`###` headings, `-` and `1.` list lines, `|` tables, `**bold**` and
/// `[label](url)` (the label only, not tappable), blank-line separated
/// paragraphs. Anything else is shown as text. [skipTitle]: a first `# ` heading
/// with this text is left out (the page's app bar already says it).
class LegalMarkdown extends StatelessWidget {
  const LegalMarkdown(this.source, {super.key, this.skipTitle});

  final String source;
  final String? skipTitle;

  static final _heading = RegExp(r'^(#{1,3})\s+(.*)$');
  static final _tableRule = RegExp(r'^\|?[\s:|-]+\|[\s:|-]*$');
  static final _bullet = RegExp(r'^\s*[-*]\s+(.*)$');
  static final _numbered = RegExp(r'^\s*(\d+\.)\s+(.*)$');

  /// Wider than a phone: a table of this many columns scrolls sideways.
  static const _wideColumns = 3;
  static const _cellWidth = 150.0;

  static bool _isTable(String line) => line.trimLeft().startsWith('|');

  static bool _startsBlock(String line) =>
      line.trim().isEmpty ||
      _heading.hasMatch(line) ||
      _isTable(line) ||
      _bullet.hasMatch(line) ||
      _numbered.hasMatch(line);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final body = theme.bodyMedium ?? const TextStyle();
    final blocks = <Widget>[];
    final lines = source.replaceAll('\r\n', '\n').split('\n');
    var skip = skipTitle != null;
    var i = 0;
    while (i < lines.length) {
      final line = lines[i].trimRight();
      if (line.trim().isEmpty) {
        i++;
        continue;
      }
      final heading = _heading.firstMatch(line);
      final bullet = _bullet.firstMatch(line);
      final numbered = _numbered.firstMatch(line);
      if (heading != null) {
        i++;
        final isTitle = heading.group(1)!.length == 1;
        if (skip && isTitle && heading.group(2)!.trim() == skipTitle!.trim()) {
          skip = false;
          continue;
        }
        skip = false;
        final style = switch (heading.group(1)!.length) {
          1 => theme.titleLarge,
          2 => theme.titleMedium,
          _ => theme.titleSmall,
        };
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text.rich(
              _inline(heading.group(2)!, style ?? body, bold: true),
            ),
          ),
        );
      } else if (_isTable(line)) {
        final rows = <List<String>>[];
        while (i < lines.length && _isTable(lines[i])) {
          if (!_tableRule.hasMatch(lines[i].trim())) rows.add(_cells(lines[i]));
          i++;
        }
        blocks.add(_table(context, rows, body));
      } else if (bullet != null || numbered != null) {
        i++;
        blocks.add(
          _item(
            bullet != null ? '•' : numbered!.group(1)!,
            bullet?.group(1) ?? numbered!.group(2)!,
            body,
          ),
        );
      } else {
        // the first line is always taken, so a line that no block rule knows
        // (`####`, `#notice`) is a paragraph and never stalls the loop
        final paragraph = <String>[line];
        i++;
        while (i < lines.length && !_startsBlock(lines[i])) {
          paragraph.add(lines[i].trimRight());
          i++;
        }
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text.rich(_inline(paragraph.join('\n'), body)),
          ),
        );
      }
    }
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: blocks,
      ),
    );
  }

  static Widget _item(String marker, String text, TextStyle body) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, child: Text(marker, style: body)),
        Expanded(child: Text.rich(_inline(text, body))),
      ],
    ),
  );

  static List<String> _cells(String row) {
    var t = row.trim();
    if (t.startsWith('|')) t = t.substring(1);
    if (t.endsWith('|')) t = t.substring(0, t.length - 1);
    return t.split('|').map((c) => c.trim()).toList();
  }

  Widget _table(BuildContext context, List<List<String>> rows, TextStyle body) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final width = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    final wide = width >= _wideColumns;
    final table = Table(
      border: TableBorder.all(color: Theme.of(context).dividerColor),
      defaultColumnWidth: wide
          ? const FixedColumnWidth(_cellWidth)
          : const FlexColumnWidth(),
      children: [
        for (var r = 0; r < rows.length; r++)
          TableRow(
            children: [
              for (var c = 0; c < width; c++)
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text.rich(
                    _inline(
                      c < rows[r].length ? rows[r][c] : '',
                      body,
                      bold: r == 0,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: wide
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: table,
            )
          : table,
    );
  }

  static final _inlineMark = RegExp(r'\*\*(.+?)\*\*|\[([^\]]+)\]\(([^)]*)\)');

  static TextSpan _inline(String text, TextStyle base, {bool bold = false}) {
    final style = bold ? base.copyWith(fontWeight: FontWeight.w700) : base;
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in _inlineMark.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      spans.add(
        m.group(1) != null
            ? TextSpan(
                text: m.group(1),
                style: const TextStyle(fontWeight: FontWeight.w700),
              )
            : TextSpan(text: m.group(2)),
      );
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: style, children: spans);
  }
}
