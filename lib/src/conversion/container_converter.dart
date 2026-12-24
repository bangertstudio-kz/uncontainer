import 'package:analyzer/dart/ast/ast.dart';

import 'container_call.dart';
import 'dart_file.dart';
import 'finding.dart';
import 'layer.dart';
import 'skip_rule.dart';
import 'source_rewriter.dart';

/// Finds the containers of a file and writes the widgets that replace them.
class ContainerConverter extends SourceRewriter {
  ContainerConverter(super.file);

  @override
  Set<String> get widgets => const {'Container'};

  /// Whether [node] is a Flutter `Container` that no [SkipRule] keeps.
  bool canReplace(InstanceCreationExpression node) =>
      node.constructorName.type.element.isFlutter('Container') &&
      SkipRule.firstReason(ContainerCall(file, node)) == null;

  /// The code that replaces [node], with the containers inside it converted.
  String replacementOf(InstanceCreationExpression node) => source(node);

  // Finding containers

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type;
    if (type.element == null) reportUnresolved(type.name.lexeme, node);
    if (!type.element.isFlutter('Container')) {
      return super.visitInstanceCreationExpression(node);
    }

    final call = ContainerCall(file, node);
    if (SkipRule.firstReason(call) case final reason?) {
      report(Finding.skipped(file.lineOf(node), reason));
      return super.visitInstanceCreationExpression(node);
    }
    replace(node, _replacement(call));
  }

  // Writing widgets

  String _replacement(ContainerCall call) {
    final layers = call.layers;
    // Before the child is rendered, so that parents are listed first.
    report(Finding.converted(file.lineOf(call.node), call.widgets));
    if (layers.isEmpty) return _bareChild(call);

    var widget = switch (call.child) {
      null => null,
      final child => source(child),
    };
    for (final layer in layers.reversed) {
      widget = _widget(call, layer, child: widget);
    }
    return widget!;
  }

  String _widget(ContainerCall call, Layer layer, {String? child}) {
    final key = call.arguments['key'];
    final arguments = [
      if (key != null && layer == call.layers.first) 'key: ${source(key)}',
      if (layer == Layer.constraints && call.hasSize)
        _tightenedConstraints(call)
      else if (layer == Layer.padding)
        _paddingWithBorder(call)
      else
        ..._parameters(call, layer),
      if (layer == Layer.foreground)
        'position: ${call.prefix}DecorationPosition.foreground',
      // The trailing comma makes the formatter split nested widgets.
      if (child != null) 'child: $child,',
    ];
    return '${call.prefix}${layer.widget}(${arguments.join(', ')})';
  }

  List<String> _parameters(ContainerCall call, Layer layer) => [
    for (final MapEntry(key: argument, value: parameter)
        in layer.parameters.entries)
      if (call.arguments[argument] case final value?)
        '$parameter: ${source(value)}',
  ];

  String _tightenedConstraints(ContainerCall call) {
    final constraints = operand(call.arguments['constraints']!);
    final size = _parameters(call, Layer.size).join(', ');
    return 'constraints: $constraints.tighten($size)';
  }

  String _paddingWithBorder(ContainerCall call) {
    final padding = call.arguments['padding'];
    final border = call.borderPadding?.code;
    final sum = switch ((padding, border)) {
      (final padding?, final border?) => '${operand(padding)}.add($border)',
      (final padding?, null) => source(padding),
      (null, _) => border!,
    };
    return 'padding: $sum';
  }

  String _bareChild(ContainerCall call) => _acceptsAnything(call.node.parent)
      ? source(call.child!)
      : operand(call.child!);

  /// Whether [parent] takes any expression without parentheses.
  bool _acceptsAnything(AstNode? parent) => switch (parent) {
    ArgumentList() ||
    NamedArgument() ||
    ListLiteral() ||
    ReturnStatement() ||
    ExpressionFunctionBody() ||
    VariableDeclaration() => true,
    _ => false,
  };
}
