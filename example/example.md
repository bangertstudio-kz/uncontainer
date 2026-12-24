# Example

```shell
uncontainer          # show what would change
uncontainer --apply  # rewrite the files
```

Before:

```dart
Container(
  margin: const EdgeInsets.all(8),
  width: 100,
  color: const Color(0xFFFF0000),
  child: const Text('Hi'),
)
```

After:

```dart
Padding(
  padding: const EdgeInsets.all(8),
  child: SizedBox(
    width: 100,
    child: ColoredBox(color: const Color(0xFFFF0000), child: const Text('Hi')),
  ),
)
```

`lib/before.dart` and `lib/after.dart` hold more pairs, one per argument.
