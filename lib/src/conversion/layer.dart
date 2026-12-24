/// The widgets a `Container` is made of, in the order `Container.build` nests
/// them: outermost first.
enum Layer {
  /// A `Transform`, for `transform`.
  transform(
    'Transform',
    {'transform': 'transform'},
    options: {'transformAlignment': 'alignment'},
  ),

  /// The outer `Padding`, for `margin`.
  margin('Padding', {'margin': 'padding'}),

  /// A `ConstrainedBox`, for `constraints`.
  constraints('ConstrainedBox', {'constraints': 'constraints'}),

  /// A `SizedBox`, for `width` and `height`.
  size('SizedBox', {'width': 'width', 'height': 'height'}),

  /// A `DecoratedBox` painted over the child, for `foregroundDecoration`.
  foreground('DecoratedBox', {'foregroundDecoration': 'decoration'}),

  /// A `DecoratedBox` painted behind the child, for `decoration`.
  decoration('DecoratedBox', {'decoration': 'decoration'}),

  /// A `ColoredBox`, for `color`.
  color(
    'ColoredBox',
    {'color': 'color'},
    options: {'isAntiAlias': 'isAntiAlias'},
  ),

  /// The inner `Padding`, for `padding`.
  padding('Padding', {'padding': 'padding'}),

  /// An `Align`, for `alignment`.
  alignment('Align', {'alignment': 'alignment'});

  const Layer(this.widget, this.arguments, {this.options = const {}});

  /// The name of the Flutter widget.
  final String widget;

  /// `Container` arguments that call for this widget, and what the widget
  /// calls them.
  final Map<String, String> arguments;

  /// Like [arguments], but without effect on their own.
  final Map<String, String> options;

  /// Both [arguments] and [options].
  Map<String, String> get parameters => {...arguments, ...options};

  /// Every Flutter class the new code mentions for this layer.
  List<String> get classes => [
    widget,
    if (this == foreground) 'DecorationPosition',
  ];
}
