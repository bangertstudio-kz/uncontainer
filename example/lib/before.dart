import 'package:flutter/widgets.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0x880000FF);
const _pad = EdgeInsets.fromLTRB(1, 2, 3, 4);

/// Every argument of Container, alone and combined. [x] is a small child.
List<Widget> samples(Widget x) => [
  Container(child: x),
  Container(width: 50, child: x),
  Container(height: 50, child: x),
  Container(width: 50, height: 40),
  Container(width: 50, height: 40, color: _red, alignment: Alignment.center),
  Container(width: double.infinity, child: x),
  Container(constraints: const BoxConstraints(minWidth: 60), child: x),
  Container(
    constraints: const BoxConstraints(minWidth: 60, maxHeight: 70),
    width: 30,
    height: 90,
    child: x,
  ),
  Container(color: _red, child: x),
  Container(padding: _pad, child: x),
  Container(margin: _pad, child: x),
  Container(alignment: Alignment.bottomRight, child: x),
  Container(transform: Matrix4.rotationZ(0.2), child: x),
  Container(
    transform: Matrix4.rotationZ(0.2),
    transformAlignment: Alignment.center,
    child: x,
  ),
  Container(
    decoration: BoxDecoration(
      color: _red,
      borderRadius: BorderRadius.circular(8),
    ),
    child: x,
  ),
  Container(
    foregroundDecoration: BoxDecoration(border: Border.all(width: 3)),
    child: x,
  ),
  for (final border in [true, false])
    Container(
      padding: _pad,
      decoration: BoxDecoration(border: border ? Border.all(width: 2) : null),
      child: x,
    ),
  Container(
    decoration: BoxDecoration(color: _red, border: Border.all()),
    child: x,
  ),
  Container(
    alignment: Alignment.topLeft,
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(width: 5), bottom: BorderSide()),
    ),
    child: x,
  ),
  Container(
    decoration: const BoxDecoration(
      border: Border.symmetric(vertical: BorderSide(width: 4)),
    ),
    child: x,
  ),
  Container(
    width: 50,
    height: 40,
    decoration: BoxDecoration(border: Border.all(width: 3)),
  ),
  Container(
    margin: _pad,
    padding: _pad,
    width: 80,
    height: 70,
    alignment: Alignment.topRight,
    decoration: const BoxDecoration(color: _red),
    foregroundDecoration: const BoxDecoration(color: _blue),
    transform: Matrix4.translationValues(5, 6, 0),
    child: Container(color: _blue, padding: _pad, child: x),
  ),
];
