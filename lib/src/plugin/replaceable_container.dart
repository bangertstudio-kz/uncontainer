import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_state.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../conversion/container_call.dart';
import '../conversion/dart_file.dart';
import '../conversion/finding.dart';
import '../conversion/skip_rule.dart';

/// Flags a `Container` that simpler widgets can replace.
class ReplaceableContainer extends AnalysisRule {
  ReplaceableContainer()
    : super(
        name: 'replaceable_container',
        description: 'A Container that simpler widgets can replace.',
        state: const RuleState.stable(),
      );

  static const code = LintCode(
    'replaceable_container',
    'This Container can be replaced with {0}.',
    correctionMessage: 'Run `uncontainer --apply` to replace it.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) => registry.addInstanceCreationExpression(this, _Visitor(this, context));
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this._rule, this._context);

  final ReplaceableContainer _rule;
  final RuleContext _context;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!node.constructorName.type.element.isFlutter('Container')) return;
    final unit = _context.currentUnit!;
    if (DartFile.isGenerated(unit.file.path)) return;

    final file = DartFile(
      root: unit.unit,
      content: unit.content,
      typeSystem: _context.typeSystem,
    );
    final call = ContainerCall(file, node);
    if (SkipRule.firstReason(call) != null) return;
    _rule.reportAtNode(
      node.constructorName,
      arguments: [Finding.converted(file.lineOf(node), call.widgets).message],
    );
  }
}
