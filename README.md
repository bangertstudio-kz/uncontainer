![Frame](screenshots/contributors.png)

# 📦 Uncontainer

<div align="center">
  <a href="https://pub.dev/packages/uncontainer">
    <img src="https://img.shields.io/pub/v/uncontainer?label=Pub&logo=dart" alt="Pub Package" />
  </a>
  <a href="https://pub.dev/packages/uncontainer">
    <img src="https://img.shields.io/pub/likes/uncontainer?style=flat&logo=dart&label=Likes" alt="Pub Likes" />
  </a>
  <a href="https://pub.dev/packages/uncontainer/score">
    <img src="https://img.shields.io/pub/points/uncontainer?label=Score&logo=dart" alt="Pub Score" />
  </a>
  <a href="https://pub.dev/packages/uncontainer">
    <img src="https://img.shields.io/pub/dm/uncontainer?style=flat&color=blue&logo=dart&label=Downloads" alt="Pub Monthly Downloads" />
  </a>
  <a href="https://github.com/bangertstudio-kz/uncontainer">
    <img src="https://img.shields.io/github/stars/bangertstudio-kz/uncontainer?style=flat&logo=github&colorB=deeppink&label=Stars" alt="Star on Github" />
  </a>
  <a href="https://github.com/bangertstudio-kz/uncontainer">
    <img src="https://img.shields.io/github/forks/bangertstudio-kz/uncontainer?color=orange&label=Forks&logo=github" alt="Forks on Github" />
  </a>
  <a href="https://github.com/bangertstudio-kz/uncontainer/graphs/contributors">
    <img src="https://img.shields.io/github/contributors/bangertstudio-kz/uncontainer?style=flat&logo=github&colorB=yellow&label=Contributors" alt="Contributors" />
  </a>
  <a href="https://github.com/bangertstudio-kz/uncontainer/issues">
    <img src="https://img.shields.io/github/issues/bangertstudio-kz/uncontainer?label=Issues&logo=github&color=purple" alt="Issues" />
  </a>
  <a href="https://github.com/bangertstudio-kz/uncontainer">
    <img src="https://img.shields.io/github/languages/code-size/bangertstudio-kz/uncontainer?logo=github&color=blue&label=Size" alt="Code size" />
  </a>
  <a href="https://github.com/bangertstudio-kz/uncontainer/blob/HEAD/LICENSE">
    <img src="https://img.shields.io/github/license/bangertstudio-kz/uncontainer?label=License&color=red&logo=Leanpub" alt="License" />
  </a>
  <a href="https://pub.dev/packages/uncontainer">
    <img src="https://img.shields.io/badge/Platform-macOS%20%7C%20Windows%20%7C%20Linux-blue.svg?logo=dart" alt="Platform" />
  </a>
</div>

A Dart command-line tool that rewrites every Flutter `Container` into only the widgets its arguments use. One command for the whole project.

```dart
// before
Container(margin: m, width: 100, color: c, child: x)

// after
Padding(
  padding: m,
  child: SizedBox(width: 100, child: ColoredBox(color: c, child: x)),
)
```

## 📋 Features

- 🎯 Creates only what you used: no `width`, no `SizedBox`
- 📐 Same layout and painting, in the order `Container` itself uses
- 🖍️ Underlines replaceable containers in the IDE, as an analyzer plugin, with quick fixes
- 🔍 Shows what would change before it touches a file
- 🛡️ Analyzes the new code in memory first; a file that would add a compile error is left alone
- 💬 Says which containers it skipped, and why
- 🪆 Handles nested containers, import prefixes and dot shorthands

## 🚀 Installation

### Globally

```shell
dart pub global activate uncontainer
```

### In a project (as dev dependency)

```shell
dart pub add -d uncontainer
```

Or manually in `pubspec.yaml`:

```yaml
dev_dependencies:
  uncontainer: ^0.1.0
```

Then run as `dart run uncontainer`.

## 📖 Usage

```shell
uncontainer [flags] [paths]
```

```shell
# show what would change in the current folder
uncontainer

# rewrite the files
uncontainer --apply

# only this path
uncontainer --apply lib
```

Run `flutter pub get` in the project first and commit your work: git is the undo. Rewritten files are formatted with `dart format`.

### Available Flags

| Flag | Description |
|------|-------------|
| `--apply` | Rewrite the files; without it nothing is written |
| `-h, --help` | Print usage information |

## 🖍️ Highlighting in the IDE

`uncontainer` is also an analyzer plugin. It underlines every `Container` that
`uncontainer --apply` would rewrite and names the widgets it would become. Add it
to the `analysis_options.yaml` at the root of your package, no changes to
`pubspec.yaml` required:

```yaml
plugins:
  uncontainer:
    version: ^0.1.0
    diagnostics:
      replaceable_container: warning
```

Then restart the analysis server. The same warnings show up in `dart analyze`
and `flutter analyze`, run from the package root.

On an underlined `Container`, open the quick fixes (`Alt+Enter` in Android
Studio, `Cmd+.` or `Ctrl+.` in VS Code):

- **Replace Container with the widgets it uses**: this one and those inside it.
- **Replace every Container in the file**

A quick fix looks at one file only. `uncontainer --apply` also checks that nothing
else in the project stops compiling.

| Value | Effect |
|-------|--------|
| `error`, `warning`, `info` | Underline with this severity |
| `false` | Do not underline |

To keep a single `Container`, both in the IDE and with `--apply`:

```dart
// ignore: uncontainer/replaceable_container
Container(width: 100, child: x)
```

## 🔨 What becomes what

Outermost first:

| Argument | Widget |
|---|---|
| `transform`, `transformAlignment` | `Transform` |
| `margin` | `Padding` |
| `width`, `height` | `SizedBox` |
| `constraints` | `ConstrainedBox` |
| `constraints` with `width` or `height` | `ConstrainedBox(constraints: c.tighten(...))` |
| `foregroundDecoration` | `DecoratedBox` in the foreground |
| `decoration` | `DecoratedBox`, and `Padding` for the width of its border |
| `color`, `isAntiAlias` | `ColoredBox` |
| `padding` | `Padding` |
| `alignment` | `Align` |
| only `child` | the child |

A `key` moves to the outermost widget.

`Container` keeps its child off the border, so the width of the border becomes
padding:

```dart
// before
Container(
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(border: Border.all(width: 2)),
  child: x,
)

// after
DecoratedBox(
  decoration: BoxDecoration(border: Border.all(width: 2)),
  child: Padding(
    padding: const EdgeInsets.all(8).add(const EdgeInsets.all(2)),
    child: x,
  ),
)
```

## ⚠️ What is left alone

These are reported with the line and the reason:

- One with an `// ignore: uncontainer/replaceable_container` comment.
- No `child`, unless both `width` and `height` are set: an empty `Container`
  expands, a `SizedBox` does not.
- A `decoration` whose border width is not clear from the call, such as a
  variable, a `BorderDirectional` or a `strokeAlign`: `Container` adds that
  width to its padding.
- `clipBehavior`: `Container` clips with a private Flutter class.
- An argument that may be `null` where the new widget does not accept it.
- A comment between the arguments: it would be lost.
- Only a `key` and a `child`: there is no widget to move the key to.
- A `Container` with a compile error inside.
- A `Container` whose new widget is not imported, or is a class of your own.
- A file whose conversion would add a compile error to any file in the given
  paths, for example a variable typed `Container`. Pass the whole project, not
  one folder, to have all of it checked.

`*.g.dart` and `*.freezed.dart` are skipped.

## 💡 Good to know

The compiler cannot see these, so run your tests afterwards:

- `find.byType(Container)`, `tester.widget<Container>` and `x is Container` no
  longer match a rewritten widget.
- `final list = [Container(...)]` becomes a `List<SizedBox>`, so adding another
  kind of widget to it later may throw. Write `<Widget>[...]`.
- Unwrapping `Container(child: ...)` makes the children siblings: equal keys
  that used to be hidden in separate containers now clash.

## ↩️ The way back

[tocontainer](https://pub.dev/packages/tocontainer) collects nested widgets into
a `Container`.
