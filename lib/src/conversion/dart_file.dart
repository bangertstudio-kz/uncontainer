import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';

/// The questions the converter asks about a resolved file.
class DartFile {
  /// Creates a file from its parts.
  ///
  /// Without `diagnostics`, [hasErrorIn] is always false.
  const DartFile({
    required this.root,
    required this.content,
    required this._typeSystem,
    this._diagnostics = const [],
  });

  /// Creates a file from the result of resolving it.
  DartFile.resolved(ResolvedUnitResult unit)
    : this(
        root: unit.unit,
        content: unit.content,
        typeSystem: unit.typeSystem,
        diagnostics: unit.diagnostics,
      );

  /// The syntax tree of the whole file.
  final CompilationUnit root;

  /// The source text of the file.
  final String content;
  final TypeSystem _typeSystem;
  final List<Diagnostic> _diagnostics;

  /// Whether the name of [path] ends like that of a generated file: `.g.dart` or
  /// `.freezed.dart`.
  static bool isGenerated(String path) =>
      path.endsWith('.g.dart') || path.endsWith('.freezed.dart');

  /// The line on which [node] starts, counted from 1.
  int lineOf(AstNode node) => root.lineInfo.getLocation(node.offset).lineNumber;

  /// Whether an `// ignore:` on or above the line of [node], or an
  /// `// ignore_for_file:`, names [code].
  bool isIgnored(AstNode node, String code) {
    final target = RegExp.escape(code);
    if (RegExp('// *ignore_for_file:.*$target').hasMatch(content)) return true;
    final line = lineOf(node);
    final start = root.lineInfo.getOffsetOfLine(line > 1 ? line - 2 : 0);
    final end = line < root.lineInfo.lineCount
        ? root.lineInfo.getOffsetOfLine(line)
        : content.length;
    final [above, ...own] = content.substring(start, end).split('\n');
    // Behind code, a comment belongs to its own line only.
    return RegExp('^ *// *ignore:.*$target').hasMatch(above) ||
        RegExp('// *ignore:.*$target').hasMatch(line > 1 ? own.first : above);
  }

  /// Whether [expression] is missing or its type allows null.
  bool mayBeNull(Expression? expression) {
    final type = expression?.staticType;
    return type == null || _typeSystem.isPotentiallyNullable(type);
  }

  /// Whether a compile error starts inside [node].
  bool hasErrorIn(AstNode node) => _diagnostics.any(
    (diagnostic) =>
        diagnostic.severity == Severity.error &&
        node.offset <= diagnostic.offset &&
        diagnostic.offset < node.end,
  );

  /// Whether there is a comment [within] a node that is not in any of the
  /// [kept] expressions.
  bool hasCommentOutside(
    Iterable<Expression> kept, {
    required AstNode within,
  }) => _commentsIn(within).any(
    (comment) => !kept.any(
      (expression) =>
          expression.offset <= comment.offset &&
          comment.offset < expression.end,
    ),
  );

  Iterable<Token> _commentsIn(AstNode node) sync* {
    // A comment before the first token is outside the node.
    var token = node.beginToken.next!;
    while (token.offset < node.end) {
      Token? comment = token.precedingComments;
      while (comment != null) {
        yield comment;
        comment = comment.next;
      }
      token = token.next!;
    }
  }

  /// Whether writing [name] here, behind [prefix] if there is one, means the
  /// Flutter class of that name.
  bool seesFlutter(String name, {ImportPrefixReference? prefix}) =>
      _lookup(name, prefix).isFlutter(name);

  Element? _lookup(String name, ImportPrefixReference? prefix) {
    final scope = root.declaredFragment!.scope;
    if (prefix == null) return scope.lookup(name).getter;
    return switch (scope.lookup(prefix.name.lexeme).getter) {
      final PrefixElement element => element.scope.lookup(name).getter,
      _ => null,
    };
  }
}

/// Access to the named arguments of a call.
extension NamedArguments on ArgumentList {
  /// The named arguments by name.
  Map<String, Expression> get named => {
    for (final argument in arguments.whereType<NamedArgument>())
      argument.name.lexeme: argument.argumentExpression,
  };
}

/// Recognizes the elements that Flutter declares.
extension FlutterElement on Element? {
  /// Whether this is Flutter's own [name], not a namesake.
  bool isFlutter(String name) {
    final element = this;
    return element != null &&
        element.name == name &&
        '${element.library?.uri}'.startsWith('package:flutter/');
  }
}
