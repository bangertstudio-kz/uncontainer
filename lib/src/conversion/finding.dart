/// The outcome for one file.
class Conversion {
  /// Creates the outcome from the new [source] and the [findings].
  const Conversion({required this.source, required this.findings});

  /// The new source, not formatted.
  final String source;

  /// What was found in the file, in reading order.
  final List<Finding> findings;

  /// Whether at least one finding was converted.
  bool get hasChanges => findings.any((finding) => finding.converted);
}

/// One place in the source and what happened to it.
class Finding {
  /// A `Container` became [widgets], outermost first.
  Finding.converted(this.line, List<String> widgets)
    : converted = true,
      message = widgets.isEmpty ? 'just its child' : widgets.join(' > ');

  /// A `Container` took the place of [widgets], outermost first.
  Finding.collected(this.line, List<String> widgets)
    : converted = true,
      message = 'Container (from ${widgets.join(' > ')})';

  /// It was left alone because of [reason].
  const Finding.skipped(this.line, String reason)
    : converted = false,
      message = reason;

  /// The line of the place in the original source, counted from 1.
  final int line;

  /// Whether the place was rewritten rather than skipped.
  final bool converted;

  /// The new widgets, or why there are none.
  final String message;
}
