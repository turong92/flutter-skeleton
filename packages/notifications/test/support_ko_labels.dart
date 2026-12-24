import 'dart:io';

/// Checks the Korean sets of this package: for every `class XxxLabels` in the
/// `.dart` files directly in [libSrc], the `XxxLabels.ko()` constructor must
/// name every field the main constructor has (a field it leaves out would
/// quietly stay English). With [requireAll] a Labels class without `.ko()` is a
/// problem too. Empty = fine.
List<String> koLabelProblems(String libSrc, {bool requireAll = false}) {
  final problems = <String>[];
  final fieldRe = RegExp(r'this\.(\w+)');
  final namedRe = RegExp(r'[(,\s](\w+):\s');
  for (final file in Directory(libSrc).listSync().whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    final source = file.readAsStringSync();
    for (final m in RegExp(
      r'^class (\w+Labels) \{',
      multiLine: true,
    ).allMatches(source)) {
      final name = m.group(1)!;
      final mainStart = source.indexOf('const $name(', m.start);
      final mainEnd = source.indexOf('});', mainStart);
      final koStart = source.indexOf('const $name.ko()', m.start);
      if (koStart < 0) {
        if (requireAll) problems.add('$name has no .ko()');
        continue;
      }
      final koEnd = source.indexOf(');', koStart);
      final fields = {
        for (final f in fieldRe.allMatches(
          source.substring(mainStart, mainEnd),
        ))
          f.group(1)!,
      };
      final named = {
        for (final f in namedRe.allMatches(source.substring(koStart, koEnd)))
          f.group(1)!,
      };
      for (final f in fields.difference(named)) {
        problems.add('$name.ko() leaves out $f');
      }
      for (final f in named.difference(fields)) {
        problems.add('$name.ko() names $f, which is not a field');
      }
      final body = source.substring(m.start, source.indexOf('\n}', m.start));
      for (final method in _fixedTextMethods(body, fields)) {
        problems.add('$name.$method() is a method: .ko() cannot translate it');
      }
    }
  }
  return problems..sort();
}

/// The methods of a Labels class body that return a text of their own: they
/// have a string literal and use none of the [fields], so every language gets
/// that text. It has to be a function field instead.
Iterable<String> _fixedTextMethods(String body, Set<String> fields) sync* {
  final methodRe = RegExp(
    r'^  String\??\s+(\w+)\([^)]*\)\s*(=>[\s\S]*?;$|\{[\s\S]*?^  \})',
    multiLine: true,
  );
  final literalRe = RegExp(r"'(?:[^'\\]|\\.)*'");
  final interpolationRe = RegExp(r'\$\w+|\$\{[^}]*\}');
  for (final m in methodRe.allMatches(body)) {
    final code = m.group(2)!;
    if (!literalRe.hasMatch(code)) continue;
    // The words inside a text are not code; what it interpolates is.
    final names = code.replaceAllMapped(
      literalRe,
      (l) => interpolationRe
          .allMatches(l[0]!)
          .map((i) => i[0]!.substring(1))
          .join(' '),
    );
    final used = RegExp(r'\w+').allMatches(names).map((w) => w[0]);
    if (!used.any(fields.contains)) yield m.group(1)!;
  }
}
