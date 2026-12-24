import 'dart:io';

import 'package:test/test.dart';
import 'package:uncontainer/src/run.dart';

import 'support.dart';

const _import = "import 'package:flutter/widgets.dart';\n\n";
const _box = "Widget f(Widget x) => Container(width: 1, child: x);\n";

void main() {
  Future<({int code, String out, String Function(String) read})> runOn(
    Map<String, String> files, {
    bool apply = false,
    bool withFlutter = true,
  }) async {
    final dir = project(files, withFlutter: withFlutter);
    final out = StringBuffer();
    final code = await run([if (apply) '--apply', dir.path], out);
    return (
      code: code,
      out: '$out',
      read: (String path) => File('${dir.path}/$path').readAsStringSync(),
    );
  }

  test('dry run reports and writes nothing', () async {
    final r = await runOn({'lib/a.dart': '$_import$_box'});
    expect(r.code, 0);
    expect(r.read('lib/a.dart'), '$_import$_box');
    expect(r.out, contains('a.dart:3'));
    expect(r.out, contains('SizedBox'));
    expect(r.out, contains('--apply'));
  });

  test('--apply writes formatted code', () async {
    final r = await runOn({'lib/a.dart': '$_import$_box'}, apply: true);
    expect(r.code, 0);
    expect(
      r.read('lib/a.dart'),
      '${_import}Widget f(Widget x) => SizedBox(width: 1, child: x);\n',
    );
  });

  test('a file that would stop compiling is left alone', () async {
    const typed =
        '${_import}Container f(Widget x) => Container(width: 1, child: x);\n';
    final r = await runOn({
      'lib/a.dart': typed,
      'lib/b.dart': '$_import$_box',
    }, apply: true);
    expect(r.read('lib/a.dart'), typed);
    expect(r.out, contains('would break'));
    expect(r.read('lib/b.dart'), contains('SizedBox'));
  });

  test('errors that were already there do not block a file', () async {
    final r = await runOn({
      'lib/a.dart': '$_import${_box}int broken = "s";\n',
    }, apply: true);
    expect(r.read('lib/a.dart'), contains('SizedBox'));
  });

  test('an old error does not hide a new one', () async {
    const code =
        '${_import}Widget f(Widget x) => Container(widht: 1, child: x);\n'
        'Container g(Widget x) => Container(width: 1, child: x);\n';
    final r = await runOn({'lib/a.dart': code}, apply: true);
    expect(r.read('lib/a.dart'), code);
  });

  const inferred =
      '${_import}var box = Container(width: 1, child: Widget());\n';

  test('a change that breaks another file is not made', () async {
    final r = await runOn({
      'lib/a.dart': inferred,
      'lib/b.dart': "$_import import 'a.dart';\nContainer c() => box;\n",
      'lib/c.dart': '$_import$_box',
    }, apply: true);
    expect(r.read('lib/a.dart'), inferred);
    expect(r.out, contains('b.dart'));
    expect(r.read('lib/c.dart'), contains('SizedBox'));
  });

  test('files are checked against what is really written', () async {
    const a =
        '${inferred}Container z = Container(width: 1, child: Widget());\n';
    const b =
        "$_import import 'a.dart';\n"
        'void f(Widget x) { box = Container(width: 2, child: x); }\n';
    final r = await runOn({'lib/a.dart': a, 'lib/b.dart': b}, apply: true);
    expect(r.read('lib/a.dart'), a);
    expect(r.read('lib/b.dart'), b);
  });

  test('a change that breaks another package is not made', () async {
    final r = await runOn({
      'lib/a.dart': inferred,
      'zapp/analysis_options.yaml': 'linter:\n',
      'zapp/b.dart':
          "$_import import '../lib/a.dart';\nContainer c() => box;\n",
    }, apply: true);
    expect(r.read('lib/a.dart'), inferred);
  });

  test('a file that cannot be written is reported', () async {
    final dir = project({
      'lib/a.dart': '$_import$_box',
      'lib/b.dart': '$_import$_box',
    });
    Process.runSync('chmod', ['444', '${dir.path}/lib/a.dart']);
    final out = StringBuffer();
    expect(await run(['--apply', dir.path], out), 1);
    expect('$out', contains('could not write'));
    expect(
      File('${dir.path}/lib/b.dart').readAsStringSync(),
      contains('SizedBox'),
    );
  }, testOn: '!windows');

  test('an ignore comment keeps the container', () async {
    const ignored = '// ignore: uncontainer/replaceable_container\n$_box';
    const code = '$_import$ignored\n';
    const wholeFile =
        '// ignore_for_file: uncontainer/replaceable_container\n$_import$_box';
    final r = await runOn({
      'lib/a.dart': '$code${_box.replaceFirst('f(', 'g(')}',
      'lib/b.dart': wholeFile,
    }, apply: true);
    expect(r.read('lib/a.dart'), startsWith(code));
    expect(r.read('lib/a.dart'), contains('g(Widget x) => SizedBox'));
    expect(r.read('lib/b.dart'), wholeFile);
    expect(r.out, contains('ignore comment'));
  });

  test('generated files are skipped', () async {
    final r = await runOn({
      'lib/a.g.dart': '$_import$_box',
      'lib/a.freezed.dart': '$_import$_box',
    }, apply: true);
    expect(r.read('lib/a.g.dart'), '$_import$_box');
    expect(r.read('lib/a.freezed.dart'), '$_import$_box');
  });

  test('says so when Flutter is not resolved', () async {
    final r = await runOn({'lib/a.dart': '$_import$_box'}, withFlutter: false);
    expect(r.out, contains('pub get'));
  });

  test('usage errors return 64', () async {
    final out = StringBuffer();
    expect(await run(['no/such/path'], out), 64);
    expect(await run(['--nope'], out), 64);
    expect('$out', contains('no/such/path'));
  });
}
