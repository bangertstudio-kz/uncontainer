import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/element/element.dart';

import 'project.dart';

/// Refuses new sources that would add a compile error anywhere in the project.
class CompileGuard {
  CompileGuard(this._project);

  final Project _project;
  final _errorsBefore = <String, List<String>>{};

  /// Notes the errors [path] already has. Needed for every file, also those
  /// without a `Container`: they can break too.
  void remember(String path, ResolvedUnitResult unit) =>
      _errorsBefore[path] = unit.errorMessages;

  /// Tries [sources] in memory and returns the paths that must stay as they
  /// are, each with what it would break.
  Future<Map<String, String>> refuse(Map<String, String> sources) async {
    final refused = <String, String>{};
    final accepted = {...sources.keys};
    await _project.preview(sources);

    // Taking one file back can break another, so repeat until nothing breaks.
    while (accepted.isNotEmpty) {
      final broken = await _newErrors();
      if (broken.isEmpty) break;
      final blamed = await _blame(broken, accepted);
      refused.addAll(blamed);
      accepted.removeAll(blamed.keys);
      await _project.undoPreview(blamed.keys);
    }
    return refused;
  }

  /// The first new error of every file that has one.
  Future<Map<String, String>> _newErrors() async {
    final broken = <String, String>{};
    for (final MapEntry(key: path, value: before) in _errorsBefore.entries) {
      final known = [...before];
      final now = await _project.errorsOf(path);
      final added = now.where((error) => !known.remove(error)).firstOrNull;
      if (added != null) broken[path] = added;
    }
    return broken;
  }

  /// The [accepted] files to take back because of the [broken] ones: the
  /// broken files themselves or, if none was changed, those they import.
  Future<Map<String, String>> _blame(
    Map<String, String> broken,
    Set<String> accepted,
  ) async {
    final changed = {
      for (final MapEntry(key: path, value: error) in broken.entries)
        if (accepted.contains(path)) path: error,
    };
    if (changed.isNotEmpty) return changed;
    return {
      for (final MapEntry(key: path, value: error) in broken.entries)
        for (final cause in await _nearestImports(path, accepted))
          cause: '${_project.displayName(path)}: $error',
    };
  }

  /// The [candidates] closest to [path] by imports, all of them if none is.
  Future<Set<String>> _nearestImports(
    String path,
    Set<String> candidates,
  ) async {
    final unit = await _project.resolve(path);
    final seen = <LibraryElement>{};
    var level = {?unit?.libraryElement};
    while (level.isNotEmpty) {
      seen.addAll(level);
      final found = level
          .expand((library) => library.fragments)
          .map((fragment) => fragment.source.fullName)
          .where(candidates.contains)
          .toSet();
      if (found.isNotEmpty) return found;
      level = level.expand(_dependencies).toSet().difference(seen);
    }
    return {...candidates};
  }

  Iterable<LibraryElement> _dependencies(LibraryElement library) => [
    ...library.exportedLibraries,
    for (final fragment in library.fragments) ...fragment.importedLibraries,
  ];
}
