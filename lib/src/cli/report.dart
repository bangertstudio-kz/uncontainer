import '../conversion/finding.dart';
import 'project.dart';

/// Tells the user what happened, and counts it.
class Report {
  Report(this._out, this._project);

  final StringSink _out;
  final Project _project;
  var _converted = 0;
  var _skipped = 0;
  var _files = 0;

  /// Lists the findings of a file. With a [refusal] none was converted.
  void findings(String path, Conversion conversion, {String? refusal}) {
    if (conversion.hasChanges && refusal == null) _files++;
    for (final finding in conversion.findings) {
      final place = '${_project.displayName(path)}:${finding.line}';
      if (!finding.converted) {
        _skip(place, finding.message);
      } else if (refusal != null) {
        _skip(place, 'converting this file would break $refusal');
      } else {
        _converted++;
        _out.writeln('$place → ${finding.message}');
      }
    }
  }

  void writeFailure(String path, String reason) =>
      _out.writeln('${_project.displayName(path)}: could not write: $reason');

  void summary({required bool applied, String? formatError}) {
    if (formatError != null) _out.writeln('dart format: $formatError');
    final verb = applied ? 'Converted' : 'Can convert';
    _out.writeln('$verb $_converted in $_files file(s), skipped $_skipped.');
    if (!applied && _converted > 0) {
      _out.writeln('Run with --apply to rewrite.');
    }
  }

  void _skip(String place, String reason) {
    _skipped++;
    _out.writeln('$place skipped: $reason');
  }
}
