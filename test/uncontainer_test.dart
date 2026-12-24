import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:test/test.dart';
import 'package:uncontainer/src/uncontain.dart';

import 'support.dart';

const _header = '''
import 'package:flutter/widgets.dart';
import 'package:flutter/widgets.dart' as w;
late Widget x; late Widget? maybe; late Key k; late Color c; late Color? maybeColor;
late EdgeInsets p; late EdgeInsets m; late BoxConstraints b; late bool flag;
late Decoration d; late Matrix4 t; late AlignmentGeometry a; late double? size; late Clip clip; late double n; late Border border; double call() => 1;
class S { static const none = Clip.hardEdge; }
''';

typedef Result = ({String expression, List<Finding> findings});

/// Every case is a file of one shared package: starting the analyzer is the
/// slow part, so it happens once.
final _cases = <String>[];
late final String _root;
late final AnalysisContextCollection _contexts;

/// Registers [expression] and returns a function that converts it.
Future<Result> Function() convert(
  String expression, {
  String header = _header,
}) {
  final prefix = '$header\nObject? f() => ';
  final path = 'lib/case${_cases.length}.dart';
  _cases.add('$prefix$expression;');
  return () async {
    final file = '$_root/$path';
    final unit =
        await _contexts.contextFor(file).currentSession.getResolvedUnit(file)
            as ResolvedUnitResult;
    final result = uncontain(unit);
    return (
      expression: result.source.substring(
        prefix.length,
        result.source.length - 1,
      ),
      findings: result.findings,
    );
  };
}

/// Layout of the code is `dart format`'s job, so whitespace does not count.
String squash(String s) =>
    s.replaceAll(RegExp(r'\s'), '').replaceAll(',)', ')');

void converts(String before, String after) {
  final result = convert(before);
  test(before, () async {
    expect(squash((await result()).expression), squash(after));
  });
}

void skips(String before, String reason) {
  final convertCase = convert(before);
  test('skips $before', () async {
    final result = await convertCase();
    expect(result.expression, before);
    expect(result.findings.single.converted, isFalse);
    expect(result.findings.single.message, contains(reason));
  });
}

void main() {
  late final void Function() dispose;
  setUpAll(() {
    final (dir, disposeProject) = createProject({
      for (final (i, text) in _cases.indexed) 'lib/case$i.dart': text,
    });
    dispose = disposeProject;
    _root = dir.path;
    _contexts = AnalysisContextCollection(includedPaths: [_root]);
  });
  tearDownAll(() async {
    await _contexts.dispose();
    dispose();
  });

  group('one argument', () {
    converts('Container(child: x)', 'x');
    converts('Container(width: 1, child: x)', 'SizedBox(width: 1, child: x)');
    converts('Container(height: 1, child: x)', 'SizedBox(height: 1, child: x)');
    converts(
      'Container(width: size, child: x)',
      'SizedBox(width: size, child: x)',
    );
    converts(
      'Container(constraints: b, child: x)',
      'ConstrainedBox(constraints: b, child: x)',
    );
    converts('Container(color: c, child: x)', 'ColoredBox(color: c, child: x)');
    converts(
      'Container(padding: p, child: x)',
      'Padding(padding: p, child: x)',
    );
    converts('Container(margin: m, child: x)', 'Padding(padding: m, child: x)');
    converts(
      'Container(alignment: a, child: x)',
      'Align(alignment: a, child: x)',
    );
    converts(
      'Container(transform: t, child: x)',
      'Transform(transform: t, child: x)',
    );
    converts(
      'Container(decoration: BoxDecoration(color: c), child: x)',
      'DecoratedBox(decoration: BoxDecoration(color: c), child: x)',
    );
    converts(
      'Container(foregroundDecoration: d, child: x)',
      'DecoratedBox(decoration: d, position: DecorationPosition.foreground, child: x)',
    );
  });

  group('combinations', () {
    converts('Container(width: 1, height: 2)', 'SizedBox(width: 1, height: 2)');
    converts(
      'Container(width: 1, height: 2, color: c, alignment: a)',
      'SizedBox(width: 1, height: 2, child: ColoredBox(color: c))',
    );
    converts(
      'Container(constraints: b, width: 1, child: x)',
      'ConstrainedBox(constraints: b.tighten(width: 1), child: x)',
    );
    converts(
      'Container(constraints: flag ? b : b, width: 1, child: x)',
      'ConstrainedBox(constraints: (flag ? b : b).tighten(width: 1), child: x)',
    );
    converts(
      'Container(constraints: .tightFor(width: 3), height: 1, child: x)',
      'ConstrainedBox(constraints: .tightFor(width: 3).tighten(height: 1), child: x)',
    );
    converts(
      'Container(alignment: .center, child: x)',
      'Align(alignment: .center, child: x)',
    );
    converts(
      'Container(color: c, isAntiAlias: false, child: x)',
      'ColoredBox(color: c, isAntiAlias: false, child: x)',
    );
    converts(
      'Container(transform: t, transformAlignment: a, child: x)',
      'Transform(transform: t, alignment: a, child: x)',
    );
    converts(
      'Container(clipBehavior: Clip.none, color: c, child: x)',
      'ColoredBox(color: c, child: x)',
    );
    converts(
      'Container(key: k, margin: m, color: c, child: x)',
      'Padding(key: k, padding: m, child: ColoredBox(color: c, child: x))',
    );
    converts(
      'w.Container(foregroundDecoration: d, child: x)',
      'w.DecoratedBox(decoration: d, position: w.DecorationPosition.foreground, child: x)',
    );
    converts(
      'Container(child: x, alignment: a, padding: p, decoration: const BoxDecoration(), foregroundDecoration: d, width: 1, constraints: b, margin: m, transform: t, key: k)',
      'Transform(key: k, transform: t, child: Padding(padding: m, child: ConstrainedBox(constraints: b.tighten(width: 1), child: DecoratedBox(decoration: d, position: DecorationPosition.foreground, child: DecoratedBox(decoration: const BoxDecoration(), child: Padding(padding: p, child: Align(alignment: a, child: x)))))))',
    );
    converts(
      'Container(color: c, child: Column(children: [Container(width: 1, child: x)]))',
      'ColoredBox(color: c, child: Column(children: [SizedBox(width: 1, child: x)]))',
    );
    converts(
      'Container(color: c, child: /* why */ x)',
      'Container(color: c, child: /* why */ x)',
    );
    converts(
      'Container(color: c, child: Column(children: [/* why */ x]))',
      'ColoredBox(color: c, child: Column(children: [/* why */ x]))',
    );
  });

  group('a bare child keeps its precedence', () {
    converts('Container(child: flag ? x : x).pad(8)', '(flag ? x : x).pad(8)');
    converts('Container(child: maybe ?? x).pad(8)', '(maybe ?? x).pad(8)');
    converts(
      'flag ? x : Container(child: x..pad(1))',
      'flag ? x : (x..pad(1))',
    );
    converts('Container(child: flag ? x : x)', 'flag ? x : x');
    converts('[Container(child: flag ? x : x)]', '[flag ? x : x]');
  });

  group('a border becomes padding', () {
    void withBorder(String border, String insets) => converts(
      'Container(decoration: BoxDecoration(border: $border), child: x)',
      'DecoratedBox(decoration: BoxDecoration(border: $border), child: Padding(padding: $insets, child: x))',
    );
    withBorder('Border.all()', 'const EdgeInsets.all(1)');
    withBorder('Border.all(color: c, width: 2)', 'const EdgeInsets.all(2)');
    withBorder('.all(width: 2)', 'const EdgeInsets.all(2)');
    withBorder('Border.all(width: n * 2)', 'EdgeInsets.all(n * 2)');
    withBorder(
      'Border.all(width: flag ? 2 : 1)',
      'EdgeInsets.all(flag ? 2 : 1)',
    );
    withBorder(
      'const Border(bottom: BorderSide(), top: BorderSide(width: 0.5))',
      'const EdgeInsets.only(bottom: 1, top: 0.5)',
    );
    withBorder(
      'Border(top: BorderSide.none, left: BorderSide(width: n))',
      'EdgeInsets.only(left: n)',
    );
    withBorder(
      'Border(top: flag ? BorderSide() : BorderSide.none)',
      'EdgeInsets.only(top: flag ? 1 : 0)',
    );
    withBorder(
      'Border.symmetric(horizontal: BorderSide(width: 2))',
      'const EdgeInsets.symmetric(vertical: 2)',
    );
    withBorder(
      'Border.fromBorderSide(BorderSide(width: 3))',
      'const EdgeInsets.all(3)',
    );
    withBorder(
      'flag ? Border.all() : null',
      'flag ? const EdgeInsets.all(1) : EdgeInsets.zero',
    );
    converts(
      'Container(padding: p, decoration: BoxDecoration(border: Border.all()), child: x)',
      'DecoratedBox(decoration: BoxDecoration(border: Border.all()), child: Padding(padding: p.add(const EdgeInsets.all(1)), child: x))',
    );
    converts(
      'Container(padding: .all(8), decoration: BoxDecoration(border: Border.all()), child: x)',
      'DecoratedBox(decoration: BoxDecoration(border: Border.all()), child: Padding(padding: .all(8).add(const EdgeInsets.all(1)), child: x))',
    );
    converts(
      'Container(padding: flag ? p : m, decoration: BoxDecoration(border: Border.all()), child: x)',
      'DecoratedBox(decoration: BoxDecoration(border: Border.all()), child: Padding(padding: (flag ? p : m).add(const EdgeInsets.all(1)), child: x))',
    );
    converts(
      'w.Container(decoration: w.BoxDecoration(border: w.Border.all()), child: x)',
      'w.DecoratedBox(decoration: w.BoxDecoration(border: w.Border.all()), child: w.Padding(padding: const w.EdgeInsets.all(1), child: x))',
    );
    converts(
      'Container(width: 1, height: 2, decoration: BoxDecoration(border: Border.all()))',
      'SizedBox(width: 1, height: 2, child: DecoratedBox(decoration: BoxDecoration(border: Border.all())))',
    );
    converts(
      'Container(decoration: BoxDecoration(border: null), child: x)',
      'DecoratedBox(decoration: BoxDecoration(border: null), child: x)',
    );

    void unknown(String border) => skips(
      'Container(decoration: BoxDecoration(border: $border), child: x)',
      'border',
    );
    unknown('border');
    unknown('Border.all(width: call())');
    unknown('Border.all(strokeAlign: 0)');
    unknown('Border(top: BorderSide(strokeAlign: 0))');
    unknown('call() > 0 ? Border.all() : null');
  });

  group('leaves alone', () {
    skips(
      'Container(decoration: BoxDecoration(), clipBehavior: flag ? Clip.hardEdge : Clip.none, child: x)',
      'clipBehavior',
    );
    skips(
      'Container(decoration: BoxDecoration(), clipBehavior: S.none, child: x)',
      'clipBehavior',
    );
    skips('Container(widht: 100, child: x)', 'error');
    skips('Container(x, width: 100, child: x)', 'error');
    skips('Container(width: 100, width: 200, child: x)', 'error');
    skips('Container(width: 1, child: x, color c)', 'error');
    skips(
      'Container(width: 1, height: 2, alignment: flag ? a /* why */ : a)',
      'comment',
    );
    skips('Container()', 'no child');
    skips('Container(height: 1, color: c)', 'no child');
    skips('Container(width: size, height: 1)', 'no child');
    skips('Container(constraints: b)', 'no child');
    skips('Container(color: c, child: maybe)', 'child may be null');
    skips('Container(color: maybeColor, child: x)', 'color may be null');
    skips('Container(decoration: d, child: x)', 'decoration');
    skips(
      'Container(decoration: BoxDecoration(border: BorderDirectional()), child: x)',
      'decoration',
    );
    skips(
      'Container(decoration: BoxDecoration(), clipBehavior: Clip.hardEdge, child: x)',
      'clipBehavior',
    );
    skips('Container(color: c, /* why */ child: x)', 'comment');
    skips('Container(key: k, child: x)', 'key');
  });

  final nested = convert(
    'Container(key: k, child: Container(width: 1, child: x))',
  );
  test('converts inside a container it skips', () async {
    final result = await nested();
    expect(
      squash(result.expression),
      squash('Container(key: k, child: SizedBox(width: 1, child: x))'),
    );
    expect(result.findings.map((f) => f.converted), [false, true]);
  });

  for (final (name, header, expression) in [
    (
      "someone else's ColoredBox",
      'class ColoredBox extends Widget { ColoredBox({Color? color, Widget? child}); }',
      'Container(color: c, child: x)',
    ),
    (
      "someone else's BoxDecoration",
      'class BoxDecoration extends Decoration {}',
      'Container(decoration: BoxDecoration(), child: x)',
    ),
  ]) {
    final convertCase = convert(expression, header: '$_header$header');
    test('is not fooled by $name', () async {
      final result = await convertCase();
      expect(result.expression, expression);
      expect(result.findings.single.converted, isFalse);
    });
  }

  final hidden = convert(
    'Container(color: c, child: x)',
    header:
        "import 'package:flutter/widgets.dart' show Container, Color, Widget;\n"
        'late Color c; late Widget x;',
  );
  test('needs the new widget to be imported', () async {
    final result = await hidden();
    expect(result.findings.single.message, contains('ColoredBox'));
    expect(result.findings.single.converted, isFalse);
  });

  final foreign = convert(
    'Container(width: 1)',
    header: 'class Container { Container({int? width}); }',
  );
  test("ignores someone else's Container", () async {
    final result = await foreign();
    expect(result.expression, 'Container(width: 1)');
    expect(result.findings, isEmpty);
  });
}
