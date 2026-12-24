import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/precedence.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:meta/meta.dart';

import 'dart_file.dart';
import 'finding.dart';

typedef _Edit = ({int offset, int end, String text});

/// Walks a file and replaces constructor calls, also those inside each other.
///
/// Subclasses decide in [visitInstanceCreationExpression] what to [replace].
abstract class SourceRewriter extends RecursiveAstVisitor<void> {
  /// Creates a rewriter for [file].
  SourceRewriter(this.file);

  /// The file to rewrite.
  final DartFile file;
  final _findings = <Finding>[];
  var _edits = <_Edit>[];

  /// The Flutter widgets this rewriter looks for.
  Set<String> get widgets;

  /// Rewrites the whole [file] and returns its new source with the findings.
  ///
  /// Call it once: the findings add up.
  Conversion convert() => Conversion(
    source: _render(file.root, 0, file.content.length),
    findings: _findings,
  );

  /// Puts [text] in the place of [node].
  @protected
  void replace(AstNode node, String text) =>
      _edits.add((offset: node.offset, end: node.end, text: text));

  /// Adds [finding] to the outcome.
  @protected
  void report(Finding finding) => _findings.add(finding);

  /// Without Flutter a constructor call looks like a call of a function.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.element == null) {
      reportUnresolved(node.methodName.name, node);
    }
    super.visitMethodInvocation(node);
  }

  /// Reports [node] as skipped because [name] is not resolved, if [name] is one
  /// of the [widgets].
  @protected
  void reportUnresolved(String name, AstNode node) {
    if (!widgets.contains(name)) return;
    report(
      Finding.skipped(
        file.lineOf(node),
        '$name is not resolved, run `flutter pub get` first',
      ),
    );
  }

  /// The source of [node] with everything inside it rewritten.
  @protected
  String source(AstNode node) => _render(node, node.offset, node.end);

  /// [source], safe to follow with `.method()`.
  @protected
  String operand(Expression node) =>
      node.precedence < Precedence.postfix ? '(${source(node)})' : source(node);

  /// The text from [start] to [end] with the edits inside [node] applied.
  String _render(AstNode node, int start, int end) {
    final outerEdits = _edits;
    _edits = [];
    node.accept(this);

    final text = StringBuffer();
    var position = start;
    for (final edit in _edits) {
      text
        ..write(file.content.substring(position, edit.offset))
        ..write(edit.text);
      position = edit.end;
    }
    text.write(file.content.substring(position, end));

    _edits = outerEdits;
    return text.toString();
  }
}
