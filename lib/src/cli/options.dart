import 'dart:io';

import 'package:args/args.dart';

/// The parsed command line.
class Options {
  const Options._({
    required this.apply,
    required this.help,
    required this.paths,
  });

  /// Throws [UnknownFlag] or [MissingPath].
  factory Options.parse(List<String> arguments) {
    final ArgResults results;
    try {
      results = _parser.parse(arguments);
    } on FormatException catch (e) {
      throw UnknownFlag(e.message);
    }
    for (final path in results.rest) {
      if (FileSystemEntity.typeSync(path) == FileSystemEntityType.notFound) {
        throw MissingPath(path);
      }
    }
    return Options._(
      apply: results.flag('apply'),
      help: results.flag('help'),
      paths: results.rest.isEmpty ? const ['.'] : results.rest,
    );
  }

  static final _parser = ArgParser()
    ..addFlag('apply', negatable: false, help: 'Rewrite the files.')
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');

  /// The description of every flag.
  static String get flags => _parser.usage;

  final bool apply;
  final bool help;
  final List<String> paths;
}

class UnknownFlag implements Exception {
  const UnknownFlag(this.message);

  final String message;
}

class MissingPath implements Exception {
  const MissingPath(this.path);

  final String path;
}
