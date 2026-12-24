import 'package:analyzer/dart/analysis/results.dart';

import 'conversion/container_converter.dart';
import 'conversion/dart_file.dart';
import 'conversion/finding.dart';

export 'conversion/finding.dart';

/// Rewrites every Flutter `Container` in [unit] that can be rewritten without
/// changing the layout.
Conversion uncontain(ResolvedUnitResult unit) =>
    ContainerConverter(DartFile.resolved(unit)).convert();
