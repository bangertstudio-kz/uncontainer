// The reflective loader finds tests by their test_ prefix.
// ignore_for_file: non_constant_identifier_names

// The server's own entry point is the only way to run a fix like the IDE does.
// ignore_for_file: implementation_imports
import 'package:analysis_server_plugin/edit/fix/dart_fix_context.dart';
import 'package:analysis_server_plugin/src/correction/dart_change_workspace.dart';
import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analysis_server_plugin/src/correction/fix_processor.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/instrumentation/service.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:uncontainer/src/plugin/replace_container.dart';
import 'package:uncontainer/src/plugin/replaceable_container.dart';

import 'support.dart';

void main() {
  setUpAll(
    () => registeredFixGenerators.registerFixForLint(
      ReplaceableContainer.code,
      ReplaceContainer.new,
    ),
  );
  defineReflectiveSuite(() {
    defineReflectiveTests(ReplaceContainerTest);
  });
}

@reflectiveTest
class ReplaceContainerTest extends AnalysisRuleTest {
  static const _import = "import 'package:flutter/widgets.dart';\n\n";
  static const _nested =
      '${_import}Widget f(Widget x, Color c) => Container(\n'
      '  color: c,\n'
      '  child: Column(children: [Container(width: 1, child: x)]),\n'
      ');\n'
      '\n'
      'Widget g(Widget x) => Container(height: 2, child: x);\n';

  @override
  void setUp() {
    rule = ReplaceableContainer();
    newPackage('flutter').addFile('lib/widgets.dart', flutterStub);
    super.setUp();
  }

  void test_replaces_one_container_and_those_inside() async {
    expect(
      await _apply(ReplaceContainer.single, _nested, at: 'Container('),
      _nested
          .replaceFirst('Container(\n', 'ColoredBox(\n')
          .replaceFirst('Container(width', 'SizedBox(width'),
    );
  }

  void test_replaces_only_the_inner_container() async {
    expect(
      await _apply(ReplaceContainer.single, _nested, at: 'Container(width'),
      _nested.replaceFirst('Container(width', 'SizedBox(width'),
    );
  }

  void test_replaces_the_whole_file_from_an_inner_container() async {
    expect(
      await _apply(ReplaceContainer.inFile, _nested, at: 'Container(width'),
      _nested
          .replaceFirst('Container(\n', 'ColoredBox(\n')
          .replaceAll('Container(', 'SizedBox('),
    );
  }

  /// The code after the fix of [kind] on the container that starts [at].
  Future<String> _apply(FixKind kind, String code, {required String at}) async {
    final path = newFile('$testPackageLibPath/a.dart', code).path;
    final result = await resolveFile(path);
    final session = result.session;
    final fixes = await computeFixes(
      DartFixContext(
        instrumentationService: InstrumentationService.NULL_SERVICE,
        workspace: DartChangeWorkspace([session]),
        libraryResult:
            await session.getResolvedLibrary(path) as ResolvedLibraryResult,
        unitResult: result,
        error: result.diagnostics.singleWhere(
          (diagnostic) => diagnostic.offset == code.indexOf(at),
        ),
      ),
    );
    final fix = fixes.singleWhere((fix) => fix.kind == kind);
    return SourceEdit.applySequence(code, fix.change.edits.single.edits);
  }
}
