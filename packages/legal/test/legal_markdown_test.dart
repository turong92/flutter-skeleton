import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_legal/src/legal_markdown.dart';

Future<void> _pump(WidgetTester tester, String source, {String? skipTitle}) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: LegalMarkdown(source, skipTitle: skipTitle),
          ),
        ),
      ),
    );

void main() {
  testWidgets('a # line that is no heading is a paragraph and does not hang', (
    tester,
  ) async {
    await _pump(tester, '####four\n#notice\n#\nafter');

    expect(find.textContaining('####four', findRichText: true), findsOneWidget);
    expect(find.textContaining('after', findRichText: true), findsOneWidget);
  });

  testWidgets('list lines are rows of their own, bullets drawn as a dot', (
    tester,
  ) async {
    await _pump(tester, '- first\n- second\n1. one\n2. two');

    expect(find.text('•'), findsNWidgets(2));
    expect(find.text('1.'), findsOneWidget);
    expect(find.textContaining('- first', findRichText: true), findsNothing);
    expect(find.text('second', findRichText: true), findsOneWidget);
  });

  testWidgets(
    'a table of five columns scrolls sideways at a fixed cell width',
    (tester) async {
      await _pump(
        tester,
        '| a | b | c | d | e |\n|---|---|---|---|---|\n| 1 | 2 | 3 | 4 | 5 |',
      );

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.getSize(find.byType(Table)).width, greaterThan(360));
    },
  );

  testWidgets('the first title equal to skipTitle is left out', (tester) async {
    await _pump(tester, '# 이용약관\n\n## 제1조\n본문', skipTitle: '이용약관');

    expect(find.text('이용약관', findRichText: true), findsNothing);
    expect(find.text('제1조', findRichText: true), findsOneWidget);
  });
}
