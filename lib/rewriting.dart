/// What a tool needs to rewrite Flutter widgets safely: walking the source,
/// the anatomy of a `Container`, and the command line around it.
library;

export 'src/cli/rewrite_command.dart';
export 'src/conversion/border_padding.dart';
export 'src/conversion/dart_file.dart';
export 'src/conversion/finding.dart';
export 'src/conversion/layer.dart';
export 'src/conversion/source_rewriter.dart';
