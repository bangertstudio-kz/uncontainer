/// The widgets a `Container` is made of, in the order `Container.build` nests
/// them: outermost first.
enum Layer {
  transform(
    'Transform',
    {'transform': 'transform'},
    options: {'transformAlignment': 'alignment'},
  ),
  margin('Padding', {'margin': 'padding'}),
  constraints('ConstrainedBox', {'constraints': 'constraints'}),
  size('SizedBox', {'width': 'width', 'height': 'height'}),
  foreground('DecoratedBox', {'foregroundDecoration': 'decoration'}),
  decoration('DecoratedBox', {'decoration': 'decoration'}),
  color(
    'ColoredBox',
    {'color': 'color'},
    options: {'isAntiAlias': 'isAntiAlias'},
  ),
  padding('Padding', {'padding': 'padding'}),
  alignment('Align', {'alignment': 'alignment'});

  const Layer(this.widget, this.arguments, {this.options = const {}});

  final String widget;

  /// `Container` arguments that call for this widget, and what the widget
  /// calls them.
  final Map<String, String> arguments;

  /// Like [arguments], but without effect on their own.
  final Map<String, String> options;

  Map<String, String> get parameters => {...arguments, ...options};

  /// Every Flutter class the new code mentions for this layer.
  List<String> get classes => [
    widget,
    if (this == foreground) 'DecorationPosition',
  ];
}
