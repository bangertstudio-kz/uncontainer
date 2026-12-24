import 'package:analyzer/dart/analysis/analysis_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';

/// The analyzed files, which can be changed in memory only.
class Project {
  Project._(this._files, this._collection);

  factory Project.open(List<String> paths) {
    final files = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE);
    final context = files.pathContext;
    return Project._(
      files,
      AnalysisContextCollection(
        includedPaths: [
          for (final path in paths) context.normalize(context.absolute(path)),
        ],
        resourceProvider: files,
      ),
    );
  }

  final OverlayResourceProvider _files;
  final AnalysisContextCollection _collection;

  /// [path] as the user would write it.
  String displayName(String path) => _files.pathContext.relative(path);

  Stream<(String, ResolvedUnitResult)> resolvedFiles() async* {
    for (final context in _collection.contexts) {
      for (final path in context.contextRoot.analyzedFiles()) {
        if (!path.endsWith('.dart')) continue;
        if (await resolve(path) case final unit?) yield (path, unit);
      }
    }
  }

  Future<ResolvedUnitResult?> resolve(String path) async {
    final unit = await _contextOf(path).currentSession.getResolvedUnit(path);
    return unit is ResolvedUnitResult ? unit : null;
  }

  /// The messages of the compile errors in [path].
  Future<List<String>> errorsOf(String path) async {
    final result = await _contextOf(path).currentSession.getErrors(path);
    return result is ErrorsResult ? result.errorMessages : const [];
  }

  /// Replaces files in memory: [sources] maps a path to its new text.
  Future<void> preview(Map<String, String> sources) {
    sources.forEach(
      (path, source) => _files.setOverlay(
        path,
        content: source,
        modificationStamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    return _refresh(sources.keys);
  }

  /// Goes back to what is on the disk.
  Future<void> undoPreview(Iterable<String> paths) {
    paths.forEach(_files.removeOverlay);
    return _refresh(paths);
  }

  Future<void> close() => _collection.dispose();

  AnalysisContext _contextOf(String path) => _collection.contextFor(path);

  /// Tells every context, because packages can import each other.
  Future<void> _refresh(Iterable<String> paths) async {
    for (final context in _collection.contexts) {
      paths.forEach(context.changeFile);
      await context.applyPendingFileChanges();
    }
  }
}

extension ErrorMessages on AnalysisResultWithDiagnostics {
  List<String> get errorMessages => [
    for (final diagnostic in diagnostics)
      if (diagnostic.severity == Severity.error) diagnostic.message,
  ];
}
