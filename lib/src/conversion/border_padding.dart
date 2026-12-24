import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';

import 'dart_file.dart';

/// The padding a `Container` adds to make room for the border of its
/// decoration, written as code.
///
/// It is read off the source, so it works only when the decoration and its
/// border are created right in the call.
class BorderPadding {
  const BorderPadding._(this.code);

  /// No border, no padding.
  static const none = BorderPadding._(null);

  /// The padding for [decoration], or null if the source does not tell.
  /// Flutter names in the code get the import [prefix].
  static BorderPadding? of(Expression? decoration, {required String prefix}) {
    if (decoration == null) return none;
    if (decoration is! InstanceCreationExpression ||
        !decoration.constructorName.type.element.isFlutter('BoxDecoration') ||
        decoration.constructorName.name != null) {
      return null;
    }
    final border = decoration.argumentList.named['border'];
    if (border == null || border is NullLiteral) return none;
    final code = _BorderReader(prefix).insets(border);
    return code == null ? null : BorderPadding._(code);
  }

  /// An `EdgeInsets` expression, or null if there is no border.
  final String? code;

  /// Whether [expression] is this padding, with or without `const`.
  bool isWrittenAs(Expression expression) =>
      code != null && _bare(expression.toSource()) == _bare(code!);

  static String _bare(String code) => code.replaceFirst(RegExp('^const '), '');
}

/// Translates borders to insets. Every method returns null for code it does
/// not understand.
class _BorderReader {
  const _BorderReader(this._prefix);

  final String _prefix;

  String? insets(Expression border) => switch (border) {
    NullLiteral() => '${_prefix}EdgeInsets.zero',
    ParenthesizedExpression(:final expression) => insets(expression),
    ConditionalExpression() => _choice(border, insets),
    InstanceCreationExpression(:final constructorName, :final argumentList)
        when constructorName.type.element.isFlutter('Border') ||
            constructorName.type.element.isFlutter('BoxBorder') =>
      _created(constructorName.name?.name, argumentList),
    DotShorthandConstructorInvocation(
      :final constructorName,
      :final argumentList,
    )
        when constructorName.element?.enclosingElement.isFlutter('BoxBorder') ??
            false =>
      _created(constructorName.name, argumentList),
    _ => null,
  };

  String? _created(String? constructor, ArgumentList arguments) {
    final named = arguments.named;
    return switch (constructor) {
      'all' => _all(_width(named)),
      'fromBorderSide' => switch (arguments.arguments.firstOrNull) {
        // The code may be half typed.
        null => null,
        final side => _all(_sideWidth(side.argumentExpression)),
      },
      'symmetric' => _sides('symmetric', {
        // The vertical sides of a border are its left and right.
        'horizontal': ?named['vertical'],
        'vertical': ?named['horizontal'],
      }),
      null || 'fromLTRB' => _sides('only', named),
      _ => null,
    };
  }

  String? _all(String? width) =>
      width == null ? null : _edgeInsets('all', [width], [width]);

  String? _sides(String constructor, Map<String, Expression> sides) {
    final widths = <String, String>{};
    for (final MapEntry(key: name, value: side) in sides.entries) {
      final width = _sideWidth(side);
      if (width == null) return null;
      if (width != '0') widths[name] = width;
    }
    if (widths.isEmpty) return '${_prefix}EdgeInsets.zero';
    return _edgeInsets(constructor, [
      for (final MapEntry(key: name, value: width) in widths.entries)
        '$name: $width',
    ], widths.values);
  }

  String _edgeInsets(
    String constructor,
    List<String> arguments,
    Iterable<String> widths,
  ) {
    final isConst = widths.every((width) => num.tryParse(width) != null);
    return '${isConst ? 'const ' : ''}${_prefix}EdgeInsets.$constructor'
        '(${arguments.join(', ')})';
  }

  String? _sideWidth(Expression side) => switch (side) {
    ParenthesizedExpression(:final expression) => _sideWidth(expression),
    ConditionalExpression() => _choice(side, _sideWidth),
    InstanceCreationExpression(:final constructorName, :final argumentList)
        when constructorName.type.element.isFlutter('BorderSide') &&
            constructorName.name == null =>
      _width(argumentList.named),
    _
        when const {'.none', 'BorderSide.none'}.contains(side.toSource()) ||
            side.toSource() == '${_prefix}BorderSide.none' =>
      '0',
    _ => null,
  };

  /// The width of a side created with [arguments].
  String? _width(Map<String, Expression> arguments) {
    // Only a stroke that is all inside takes its full width.
    if (arguments.containsKey('strokeAlign')) return null;
    final width = arguments['width'];
    if (width == null) return '1';
    return _isRepeatable(width) ? width.toSource() : null;
  }

  /// `condition ? a : b` with both branches translated by [translate].
  String? _choice(
    ConditionalExpression choice,
    String? Function(Expression) translate,
  ) {
    if (!_isRepeatable(choice.condition)) return null;
    final then = translate(choice.thenExpression);
    final otherwise = translate(choice.elseExpression);
    if (then == null || otherwise == null) return null;
    return '${choice.condition.toSource()} ? $then : $otherwise';
  }

  /// Whether [expression] can be written twice: it calls nothing and changes
  /// nothing.
  bool _isRepeatable(Expression expression) => switch (expression) {
    IntegerLiteral() ||
    DoubleLiteral() ||
    BooleanLiteral() ||
    NullLiteral() ||
    SimpleStringLiteral() ||
    ThisExpression() ||
    SimpleIdentifier() ||
    PrefixedIdentifier() => true,
    PropertyAccess(:final target?) => _isRepeatable(target),
    ParenthesizedExpression(:final expression) => _isRepeatable(expression),
    IsExpression(:final expression) => _isRepeatable(expression),
    PostfixExpression(:final operand, :final operator) =>
      operator.type == TokenType.BANG && _isRepeatable(operand),
    PrefixExpression(:final operand, :final operator) =>
      const {TokenType.BANG, TokenType.MINUS}.contains(operator.type) &&
          _isRepeatable(operand),
    BinaryExpression(:final leftOperand, :final rightOperand) =>
      _isRepeatable(leftOperand) && _isRepeatable(rightOperand),
    ConditionalExpression(
      :final condition,
      :final thenExpression,
      :final elseExpression,
    ) =>
      [condition, thenExpression, elseExpression].every(_isRepeatable),
    _ => false,
  };
}
