/// The analyzer plugin that flags replaceable `Container`s and fixes them.
library;

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/plugin/replace_container.dart';
import 'src/plugin/replaceable_container.dart';

/// The plugin the analysis server loads.
final plugin = UncontainerPlugin();

/// Marks every `Container` that `uncontainer --apply` would rewrite, and offers
/// to do it on the spot.
class UncontainerPlugin extends Plugin {
  @override
  String get name => 'uncontainer';

  @override
  void register(PluginRegistry registry) => registry
    ..registerWarningRule(ReplaceableContainer())
    ..registerFixForRule(ReplaceableContainer.code, ReplaceContainer.new);
}
