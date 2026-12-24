import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../conversion/container_converter.dart';
import '../conversion/dart_file.dart';

/// Replaces a `Container`, and those inside it, with the widgets it uses.
class ReplaceContainer extends ResolvedCorrectionProducer {
  ReplaceContainer({required super.context});

  static const single = FixKind(
    'uncontainer.fix.replaceContainer',
    DartFixKindPriority.standard,
    'Replace Container with the widgets it uses',
  );

  static const inFile = FixKind(
    'uncontainer.fix.replaceContainer.multi',
    DartFixKindPriority.inFile,
    'Replace every Container in the file',
  );

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.acrossSingleFile;

  @override
  FixKind get fixKind => single;

  @override
  FixKind get multiFixKind => inFile;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final converter = ContainerConverter(DartFile.resolved(unitResult));
    final containers = _enclosingCreations.where(converter.canReplace);
    if (containers.isEmpty) return;
    // Edits must not overlap, so a whole file is done from the outside in.
    final target = applyingBulkFixes ? containers.last : containers.first;
    await builder.addDartFileEdit(file, (builder) {
      final range = SourceRange(target.offset, target.length);
      builder
        ..addSimpleReplacement(range, converter.replacementOf(target))
        ..format(range);
    });
  }

  /// The constructor calls around the diagnostic, innermost first.
  Iterable<InstanceCreationExpression> get _enclosingCreations sync* {
    for (AstNode? at = node; at != null; at = at.parent) {
      if (at is InstanceCreationExpression) yield at;
    }
  }
}
