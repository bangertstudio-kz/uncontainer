import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uncontainer_example/after.dart' as after;
import 'package:uncontainer_example/before.dart' as before;

const _probe = SizedBox(
  key: Key('probe'),
  width: 20,
  height: 10,
  child: ColoredBox(color: Color(0xFF00FF00)),
);

typedef _Look = ({Size size, Rect? probe, Uint8List pixels});

Future<_Look> _look(WidgetTester tester, Widget sample, bool tight) async {
  final sampleKey = GlobalKey();
  final boundary = GlobalKey();
  final child = KeyedSubtree(key: sampleKey, child: sample);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: boundary,
          child: SizedBox(
            width: 200,
            height: 150,
            child: tight ? child : Center(child: child),
          ),
        ),
      ),
    ),
  );
  final probe = find.byKey(const Key('probe'));
  final pixels = await tester.runAsync(() async {
    final image =
        await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return (
    size: tester.getSize(find.byKey(sampleKey)),
    probe: probe.evaluate().isEmpty ? null : tester.getRect(probe),
    pixels: pixels!,
  );
}

void main() {
  final containers = before.samples(_probe);
  final widgets = after.samples(_probe);

  for (final (i, container) in containers.indexed) {
    for (final tight in [false, true]) {
      testWidgets('sample $i, tight: $tight', (tester) async {
        expect(container, isA<Container>());
        expect(widgets[i], isNot(isA<Container>()));
        final a = await _look(tester, container, tight);
        final b = await _look(tester, widgets[i], tight);
        expect(b.size, a.size);
        expect(b.probe, a.probe);
        expect(listEquals(b.pixels, a.pixels), isTrue, reason: 'pixels');
      });
    }
  }
}
