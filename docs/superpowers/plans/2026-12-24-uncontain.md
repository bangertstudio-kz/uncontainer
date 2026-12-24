# uncontain Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A CLI that rewrites every Flutter `Container` into only the widgets its arguments actually use.

**Architecture:** `uncontain()` is a pure function from a resolved unit to new source plus findings. `run()` walks the files, prints findings, re-analyzes the new source through an overlay and writes it. A Flutter example proves layout equality.

**Tech Stack:** Dart, `analyzer`, `args`, `test`; Flutter only in `example/`.

**Spec:** `docs/superpowers/specs/2026-12-24-uncontain-design.md`

## Global Constraints

- SDK `^3.13.0`; dependencies: `analyzer`, `args` and nothing else at runtime.
- Without `--apply` no file is touched.
- Only `Container` from `package:flutter`; import prefix is kept.
- `*.g.dart` and `*.freezed.dart` are skipped.
- No git commits: the user has not asked for a repository.

## Review Focus

- `flutter pub get` was not run: `Container` is unresolved; say so instead of reporting "nothing to do" (Task 2).
- Dot shorthands (`alignment: .center`, `constraints: .tightFor(...)`) survive the move (Task 1).
- A low-precedence `constraints` (`a ? b : c`) is parenthesized before `.tighten` (Task 1).
- The file already has unrelated errors: it is still converted (Task 2).
- The path does not exist: usage error, exit code 64, no stack trace (Task 2).

---

### Task 1: Conversion

**Files:** Create `pubspec.yaml`, `analysis_options.yaml`, `lib/src/uncontain.dart`, `test/support.dart`, `test/uncontain_test.dart`

**Interfaces:**
- Produces: `({String source, List<Finding> findings}) uncontain(ResolvedUnitResult unit)`
- Produces: `class Finding { int line; String message; bool converted; }`
- Produces (tests): `Directory project(Map<String, String> files)`, a temp package whose `package_config.json` points `flutter` at a small stub declaring the real constructor signatures.

- [ ] **Step 1: Failing tests.** `expectConverts(before, after)` wraps an expression in a file and compares source with whitespace and trailing commas removed; `expectSkips(before, reason)` asserts unchanged source and a finding containing `reason`. Cases:
  - one per row of the spec's table, `key` on the outermost widget, all parameters together, nested containers, `w.` prefix, the Review Focus cases above
  - `Container(width: 1, height: 2)` → `SizedBox(width: 1, height: 2)`
  - `Container(constraints: c, width: 1, child: x)` → `ConstrainedBox(constraints: c.tighten(width: 1), child: x)`
  - a skipped container whose child container is still converted
  - a user's own class named `Container` is ignored
  - one skip per bullet in the spec's "Что не трогаем"
- [ ] **Step 2:** `dart test` fails: `uncontain` is undefined.
- [ ] **Step 3: Implement** as a `RecursiveAstVisitor` that collects edits; argument sources are rendered recursively so nested containers are converted inside their parent.
- [ ] **Step 4:** `dart test` passes.

### Task 2: Command

**Files:** Create `bin/uncontain.dart`, `lib/src/run.dart`, `test/run_test.dart`

**Interfaces:**
- Consumes: `uncontain`, `Finding`, `project`
- Produces: `Future<int> run(List<String> args, StringSink out)`, returning the exit code

- [ ] **Step 1: Failing tests:**
  - dry run leaves the file byte-identical and prints `path:line`
  - `--apply` writes formatted code
  - `Container f() => Container(width: 1, child: x);` is not written and is reported
  - a file with an unrelated error is still converted
  - `a.g.dart` is untouched
  - unresolved `Container` prints a message containing `pub get`
  - missing path returns 64
- [ ] **Step 2:** `dart test` fails.
- [ ] **Step 3: Implement.** Compare error counts before and after via `OverlayResourceProvider`; format written files with `dart format`.
- [ ] **Step 4:** `dart test` and `dart analyze` pass.

### Task 3: Proof on real Flutter, and docs

**Files:** Create `example/pubspec.yaml`, `example/lib/before.dart`, `example/lib/after.dart`, `example/test/same_layout_test.dart`, `README.md`, `CHANGELOG.md`, `LICENSE`, `.gitignore`

- [ ] **Step 1:** `before.dart` holds a `List<Widget> samples(Key probe)` covering every table row; `after.dart` is a copy converted by the tool itself.
- [ ] **Step 2:** The widget test pumps each pair under loose and tight constraints, compares the size and the probe child's rect, and compares rendered pixels.
- [ ] **Step 3:** `flutter test` in `example/` passes.
- [ ] **Step 4:** README covers usage, the table, what is skipped, and the `find.byType(Container)` caveat.
- [ ] **Step 5:** `dart pub publish --dry-run` reports no errors other than the missing git state.
