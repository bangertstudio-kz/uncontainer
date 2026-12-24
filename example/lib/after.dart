import 'package:flutter/widgets.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0x880000FF);
const _pad = EdgeInsets.fromLTRB(1, 2, 3, 4);

/// Every argument of Container, alone and combined. [x] is a small child.
List<Widget> samples(Widget x) => [
  x,
  SizedBox(width: 50, child: x),
  SizedBox(height: 50, child: x),
  SizedBox(width: 50, height: 40),
  SizedBox(width: 50, height: 40, child: ColoredBox(color: _red)),
  SizedBox(width: double.infinity, child: x),
  ConstrainedBox(constraints: const BoxConstraints(minWidth: 60), child: x),
  ConstrainedBox(
    constraints: const BoxConstraints(
      minWidth: 60,
      maxHeight: 70,
    ).tighten(width: 30, height: 90),
    child: x,
  ),
  ColoredBox(color: _red, child: x),
  Padding(padding: _pad, child: x),
  Padding(padding: _pad, child: x),
  Align(alignment: Alignment.bottomRight, child: x),
  Transform(transform: Matrix4.rotationZ(0.2), child: x),
  Transform(
    transform: Matrix4.rotationZ(0.2),
    alignment: Alignment.center,
    child: x,
  ),
  DecoratedBox(
    decoration: BoxDecoration(
      color: _red,
      borderRadius: BorderRadius.circular(8),
    ),
    child: x,
  ),
  DecoratedBox(
    decoration: BoxDecoration(border: Border.all(width: 3)),
    position: DecorationPosition.foreground,
    child: x,
  ),
  for (final border in [true, false])
    DecoratedBox(
      decoration: BoxDecoration(border: border ? Border.all(width: 2) : null),
      child: Padding(
        padding: _pad.add(border ? const EdgeInsets.all(2) : EdgeInsets.zero),
        child: x,
      ),
    ),
  DecoratedBox(
    decoration: BoxDecoration(color: _red, border: Border.all()),
    child: Padding(padding: const EdgeInsets.all(1), child: x),
  ),
  DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(width: 5), bottom: BorderSide()),
    ),
    child: Padding(
      padding: const EdgeInsets.only(left: 5, bottom: 1),
      child: Align(alignment: Alignment.topLeft, child: x),
    ),
  ),
  DecoratedBox(
    decoration: const BoxDecoration(
      border: Border.symmetric(vertical: BorderSide(width: 4)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: x,
    ),
  ),
  SizedBox(
    width: 50,
    height: 40,
    child: DecoratedBox(
      decoration: BoxDecoration(border: Border.all(width: 3)),
    ),
  ),
  Transform(
    transform: Matrix4.translationValues(5, 6, 0),
    child: Padding(
      padding: _pad,
      child: SizedBox(
        width: 80,
        height: 70,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: _blue),
          position: DecorationPosition.foreground,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: _red),
            child: Padding(
              padding: _pad,
              child: Align(
                alignment: Alignment.topRight,
                child: ColoredBox(
                  color: _blue,
                  child: Padding(padding: _pad, child: x),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
];
