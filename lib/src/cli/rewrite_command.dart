import 'package:analyzer/dart/analysis/results.dart';

import '../conversion/dart_file.dart';
import '../conversion/finding.dart';
import 'compile_guard.dart';
import 'file_writer.dart';
import 'options.dart';
import 'project.dart';
import 'report.dart';

/// A command line tool that rewrites Dart files.
class RewriteCommand {
  /// Creates a command that passes every resolved file to `rewrite`.
  const RewriteCommand({
    required this.name,
    required this.description,
    required this._rewrite,
  });

  /// The name of the executable, as shown in the usage.
  final String name;

  /// What the tool does, the first line of the usage.
  final String description;
  final Conversion Function(ResolvedUnitResult unit) _rewrite;

  /// Runs the tool and returns its exit code.
  Future<int> run(List<String> arguments, StringSink out) async {
    final usage =
        '$description\n\nUsage: $name [--apply] [paths]\n${Options.flags}';
    final Options options;
    try {
      options = Options.parse(arguments);
    } on UnknownFlag catch (e) {
      out.writeln('${e.message}\n\n$usage');
      return 64;
    } on MissingPath catch (e) {
      out.writeln('No such file or directory: ${e.path}');
      return 64;
    }
    if (options.help) {
      out.writeln(usage);
      return 0;
    }

    final project = Project.open(options.paths);
    try {
      return await _rewriteAll(project, Report(out, project), options);
    } finally {
      await project.close();
    }
  }

  Future<int> _rewriteAll(
    Project project,
    Report report,
    Options options,
  ) async {
    final guard = CompileGuard(project);
    final conversions = <String, Conversion>{};
    await for (final (path, unit) in project.resolvedFiles()) {
      guard.remember(path, unit);
      if (DartFile.isGenerated(path)) continue;
      final conversion = _rewrite(unit);
      if (conversion.findings.isNotEmpty) conversions[path] = conversion;
    }

    final refused = await guard.refuse({
      for (final MapEntry(key: path, value: conversion) in conversions.entries)
        if (conversion.hasChanges) path: conversion.source,
    });
    final accepted = {
      for (final MapEntry(key: path, value: conversion) in conversions.entries)
        if (conversion.hasChanges && !refused.containsKey(path))
          path: conversion.source,
    };

    final result = options.apply
        ? FileWriter().write(accepted)
        : const WriteResult();
    conversions.forEach((path, conversion) {
      if (result.failures[path] case final failure?) {
        report.writeFailure(path, failure);
      } else {
        report.findings(path, conversion, refusal: refused[path]);
      }
    });
    report.summary(applied: options.apply, formatError: result.formatError);
    return result.failures.isEmpty ? 0 : 1;
  }
}
