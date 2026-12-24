import 'container_call.dart';
import 'layer.dart';

/// A reason to leave a `Container` as it is.
abstract interface class SkipRule {
  /// All rules, in the order they are asked.
  static const all = <SkipRule>[
    Ignored(),
    HasError(),
    WidgetNotVisible(),
    ExpandsWithoutChild(),
    NullableArgument(),
    Clips(),
    DecorationMayPad(),
    KeyWithoutWidget(),
    LosesComment(),
  ];

  /// The first reason not to convert [call], or null if there is none.
  static String? firstReason(ContainerCall call) =>
      all.map((rule) => rule.reason(call)).nonNulls.firstOrNull;

  /// Why [call] must stay, or null if this rule does not mind.
  String? reason(ContainerCall call);
}

/// The user keeps it, with the same comment that silences the plugin.
class Ignored implements SkipRule {
  const Ignored();

  @override
  String? reason(ContainerCall call) =>
      call.file.isIgnored(call.node, 'uncontainer/replaceable_container')
      ? 'kept by an ignore comment'
      : null;
}

/// Broken code would lose whatever the parser did not understand.
class HasError implements SkipRule {
  const HasError();

  @override
  String? reason(ContainerCall call) =>
      call.file.hasErrorIn(call.node) ? 'there is an error inside' : null;
}

/// The new widget is not imported, or its name belongs to another class.
class WidgetNotVisible implements SkipRule {
  const WidgetNotVisible();

  @override
  String? reason(ContainerCall call) {
    for (final name in call.newClasses) {
      if (!call.file.seesFlutter(name, prefix: call.importPrefix)) {
        return '$name does not mean the Flutter one here, check the imports';
      }
    }
    return null;
  }
}

/// Without a child an unsized `Container` expands and a `SizedBox` does not.
class ExpandsWithoutChild implements SkipRule {
  const ExpandsWithoutChild();

  @override
  String? reason(ContainerCall call) {
    if (call.hasFixedSize) return null;
    if (call.child == null) return 'no child and no fixed width and height';
    return call.file.mayBeNull(call.child) ? 'child may be null' : null;
  }
}

/// `Container` accepts null where the new widget does not.
class NullableArgument implements SkipRule {
  const NullableArgument();

  @override
  String? reason(ContainerCall call) {
    for (final layer in call.layers) {
      // SizedBox accepts null too.
      if (layer == Layer.size) continue;
      for (final name in layer.arguments.keys) {
        if (call.arguments.containsKey(name) &&
            call.file.mayBeNull(call.arguments[name])) {
          return '$name may be null';
        }
      }
    }
    return null;
  }
}

/// `Container` clips with a private Flutter class.
class Clips implements SkipRule {
  const Clips();

  @override
  String? reason(ContainerCall call) {
    final clip = call.arguments['clipBehavior']?.toSource();
    final harmless = {null, '.none', 'Clip.none', '${call.prefix}Clip.none'};
    return harmless.contains(clip)
        ? null
        : 'clipBehavior has no public equivalent';
  }
}

/// `Container` adds the border width of its decoration to its own padding, so
/// the width has to be known.
class DecorationMayPad implements SkipRule {
  const DecorationMayPad();

  @override
  String? reason(ContainerCall call) => call.borderPadding == null
      ? 'the border width of the decoration is not clear from this call'
      : null;
}

/// Only a key and a child: no new widget could carry the key.
class KeyWithoutWidget implements SkipRule {
  const KeyWithoutWidget();

  @override
  String? reason(ContainerCall call) =>
      call.arguments.containsKey('key') && call.layers.isEmpty
      ? 'only a key and a child, nowhere to move the key'
      : null;
}

/// A comment outside the arguments that are moved would disappear.
class LosesComment implements SkipRule {
  const LosesComment();

  @override
  String? reason(ContainerCall call) =>
      call.file.hasCommentOutside(call.keptArguments, within: call.node)
      ? 'a comment would be lost'
      : null;
}
