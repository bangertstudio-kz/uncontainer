import 'package:analyzer/dart/ast/ast.dart';

import 'border_padding.dart';
import 'dart_file.dart';
import 'layer.dart';

/// A `Container(...)` in the source, with its arguments by name.
class ContainerCall {
  ContainerCall(this.file, this.node) : arguments = node.argumentList.named;

  final DartFile file;
  final InstanceCreationExpression node;
  final Map<String, Expression> arguments;

  /// The widgets this call needs, outermost first.
  late final List<Layer> layers = Layer.values.where(_needs).toList();

  /// The names of the new widgets, outermost first.
  List<String> get widgets => [for (final layer in layers) layer.widget];

  /// What the border adds to the padding, or null if the source does not tell.
  late final BorderPadding? borderPadding = BorderPadding.of(
    arguments['decoration'],
    prefix: prefix,
  );

  /// Every Flutter class the new code mentions.
  Iterable<String> get newClasses => [
    for (final layer in layers) ...layer.classes,
    if (_hasBorderPadding) 'EdgeInsets',
  ];

  Expression? get child => arguments['child'];

  ImportPrefixReference? get importPrefix =>
      node.constructorName.type.importPrefix;

  /// The import prefix as written, `w.` in `w.Container()`.
  String get prefix => importPrefix?.toSource() ?? '';

  bool get hasSize => _mentions(Layer.size);

  /// Whether width and height are both set for sure.
  bool get hasFixedSize =>
      !file.mayBeNull(arguments['width']) &&
      !file.mayBeNull(arguments['height']);

  /// The arguments that end up in the new code.
  Iterable<Expression> get keptArguments => {
    'key',
    'child',
    ...Layer.size.arguments.keys,
    for (final layer in layers) ...layer.parameters.keys,
  }.map((name) => arguments[name]).nonNulls;

  bool get _hasBorderPadding => borderPadding?.code != null;

  bool _needs(Layer layer) => switch (layer) {
    // Constraints take the size in.
    Layer.size => hasSize && !_mentions(Layer.constraints),
    // Container ignores alignment when there is nothing to align.
    Layer.alignment => _mentions(layer) && child != null,
    Layer.padding => _mentions(layer) || (_hasBorderPadding && child != null),
    _ => _mentions(layer),
  };

  bool _mentions(Layer layer) =>
      layer.arguments.keys.any(arguments.containsKey);
}
