// The reflective loader finds tests by their test_ prefix.
// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:uncontainer/src/plugin/replaceable_container.dart';

import 'support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ReplaceableContainerTest);
  });
}

@reflectiveTest
class ReplaceableContainerTest extends AnalysisRuleTest {
  static const _import = "import 'package:flutter/widgets.dart';\n";

  @override
  void setUp() {
    rule = ReplaceableContainer();
    newPackage('flutter').addFile('lib/widgets.dart', flutterStub);
    super.setUp();
  }

  void test_marks_the_name_and_lists_the_new_widgets() async {
    const before = '${_import}Widget f(Widget x, Color c) => ';
    await assertDiagnostics(
      '${before}Container(width: 1, color: c, child: x);',
      [
        lint(
          before.length,
          'Container'.length,
          messageContainsAll: ['SizedBox > ColoredBox'],
        ),
      ],
    );
  }

  void test_marks_nested_containers() async {
    const before = '${_import}Widget f(Widget x) => ';
    const outer = 'Container(width: 1, child: ';
    await assertDiagnostics('$before${outer}Container(height: 1, child: x));', [
      lint(before.length, 9),
      lint(before.length + outer.length, 9),
    ]);
  }

  void test_ignores_containers_the_command_skips() async {
    await assertNoDiagnostics('${_import}Widget f() => Container();');
  }

  void test_survives_half_typed_code() async {
    const before = '${_import}Widget f(Widget x) => ';
    const code =
        '${before}Container(decoration: BoxDecoration(border: Border.fromBorderSide()), child: x);';
    await resolveFile(newFile('$testPackageLibPath/a.dart', code).path);
  }

  void test_ignores_other_classes() async {
    await assertNoDiagnostics('class Container {}\nfinal c = Container();');
  }

  void test_ignores_generated_files() async {
    final file = newFile(
      '$testPackageLibPath/a.g.dart',
      '${_import}Widget f(Widget x) => Container(width: 1, child: x);',
    );
    await assertNoDiagnosticsInFile(file.path);
  }
}
