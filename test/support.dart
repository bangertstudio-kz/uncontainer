import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Same constructor signatures as Flutter, so tests need no Flutter SDK.
/// `example/` checks the result against the real one.
const flutterStub = '''
class Key { const Key(String v); }
class Widget { const Widget({Key? key}); }
class Text extends Widget { const Text(String s); }
class Column extends Widget { const Column({List<Widget> children = const []}); }
extension Pad on Widget { Widget pad(double v) => this; }
class Color { const Color(int v); }
enum Clip { none, hardEdge }
enum DecorationPosition { background, foreground }
class AlignmentGeometry {
  const AlignmentGeometry();
  static const AlignmentGeometry center = AlignmentGeometry();
}
class EdgeInsetsGeometry {
  const EdgeInsetsGeometry();
  const factory EdgeInsetsGeometry.all(double v) = EdgeInsets.all;
  EdgeInsetsGeometry add(EdgeInsetsGeometry other) => this;
}
class EdgeInsets extends EdgeInsetsGeometry {
  const EdgeInsets.all(double v);
  const EdgeInsets.only({double left = 0, double top = 0, double right = 0, double bottom = 0});
  const EdgeInsets.symmetric({double vertical = 0, double horizontal = 0});
  static const EdgeInsets zero = EdgeInsets.only();
}
class Matrix4 { Matrix4.identity(); }
class BorderSide {
  const BorderSide({Color? color, double width = 1.0, double strokeAlign = -1});
  static const BorderSide none = BorderSide(width: 0.0);
}
class BoxBorder {
  const BoxBorder();
  factory BoxBorder.all({Color? color, double width, double strokeAlign}) = Border.all;
}
class BorderDirectional extends BoxBorder { const BorderDirectional(); }
class Border extends BoxBorder {
  const Border({BorderSide top = BorderSide.none, BorderSide right = BorderSide.none,
    BorderSide bottom = BorderSide.none, BorderSide left = BorderSide.none});
  const Border.fromBorderSide(BorderSide side);
  const Border.symmetric({BorderSide vertical = BorderSide.none, BorderSide horizontal = BorderSide.none});
  factory Border.all({Color? color, double width = 1.0, double strokeAlign = -1}) => const Border();
}
class Decoration { const Decoration(); }
class BoxDecoration extends Decoration {
  const BoxDecoration({Color? color, BoxBorder? border});
}
class BoxConstraints {
  const BoxConstraints({double minWidth = 0});
  const BoxConstraints.tightFor({double? width, double? height});
  BoxConstraints tighten({double? width, double? height}) => this;
}
class Container extends Widget {
  Container({super.key, AlignmentGeometry? alignment, EdgeInsetsGeometry? padding,
    Color? color, bool isAntiAlias = true, Decoration? decoration,
    Decoration? foregroundDecoration, double? width, double? height,
    BoxConstraints? constraints, EdgeInsetsGeometry? margin, Matrix4? transform,
    AlignmentGeometry? transformAlignment, Widget? child,
    Clip clipBehavior = Clip.none});
}
class Align extends Widget {
  const Align({super.key, AlignmentGeometry alignment = AlignmentGeometry.center, Widget? child});
}
class Padding extends Widget {
  const Padding({super.key, required EdgeInsetsGeometry padding, Widget? child});
}
class ColoredBox extends Widget {
  const ColoredBox({super.key, required Color color, bool isAntiAlias = true, Widget? child});
}
class DecoratedBox extends Widget {
  const DecoratedBox({super.key, required Decoration decoration,
    DecorationPosition position = DecorationPosition.background, Widget? child});
}
class SizedBox extends Widget {
  const SizedBox({super.key, double? width, double? height, Widget? child});
}
class ConstrainedBox extends Widget {
  ConstrainedBox({super.key, required BoxConstraints constraints, Widget? child});
}
class Transform extends Widget {
  const Transform({super.key, required Matrix4 transform, AlignmentGeometry? alignment, bool transformHitTests = true, Widget? child});
}
''';

/// A temp package with [files], deleted after the current test.
Directory project(Map<String, String> files, {bool withFlutter = true}) {
  final (dir, dispose) = createProject(files, withFlutter: withFlutter);
  addTearDown(dispose);
  return dir;
}

/// A temp package with [files] and a function that deletes it;
/// `package:flutter` resolves to a stub unless [withFlutter] is false.
(Directory, void Function()) createProject(
  Map<String, String> files, {
  bool withFlutter = true,
}) {
  final root = Directory(
    Directory.systemTemp
        .createTempSync('uncontainer')
        .resolveSymbolicLinksSync(),
  );
  void write(String path, String text) => File('${root.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  write('flutter/lib/widgets.dart', flutterStub);
  write('app/pubspec.yaml', 'name: app\nenvironment:\n  sdk: ^3.13.0\n');
  write(
    'app/.dart_tool/package_config.json',
    jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final (name, uri) in [
          ('app', '../'),
          if (withFlutter) ('flutter', '../../flutter/'),
        ])
          {
            'name': name,
            'rootUri': uri,
            'packageUri': 'lib/',
            'languageVersion': '3.13',
          },
      ],
    }),
  );
  files.forEach((path, text) => write('app/$path', text));
  return (
    Directory('${root.path}/app'),
    () => root.deleteSync(recursive: true),
  );
}
