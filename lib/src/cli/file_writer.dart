import 'dart:io';

/// What went wrong while writing.
class WriteResult {
  const WriteResult({this.failures = const {}, this.formatError});

  /// Paths that could not be written, and why.
  final Map<String, String> failures;
  final String? formatError;
}

/// Writes files and formats them with `dart format`.
class FileWriter {
  /// A command line has a maximum length, so files are formatted in batches.
  static const _batchSize = 50;

  WriteResult write(Map<String, String> sources) {
    final written = <String>[];
    final failures = <String, String>{};
    sources.forEach((path, source) {
      try {
        File(path).writeAsStringSync(source);
        written.add(path);
      } on FileSystemException catch (e) {
        failures[path] = e.osError?.message ?? e.message;
      }
    });
    return WriteResult(failures: failures, formatError: _format(written));
  }

  /// Returns what `dart format` complained about, if it did.
  String? _format(List<String> paths) {
    final errors = StringBuffer();
    for (var i = 0; i < paths.length; i += _batchSize) {
      final batch = paths.skip(i).take(_batchSize);
      final result = Process.runSync(_dart, ['format', ...batch]);
      if (result.exitCode != 0) errors.write(result.stderr);
    }
    return errors.isEmpty ? null : '$errors';
  }

  /// `dart run` may execute dartvm, but `dart` is always next to it.
  String get _dart =>
      File(Platform.resolvedExecutable).parent.uri
          .resolve(Platform.isWindows ? 'dart.exe' : 'dart')
          .toFilePath();
}
