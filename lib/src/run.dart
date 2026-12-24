import 'cli/rewrite_command.dart';
import 'uncontain.dart';

/// Runs the `uncontainer` command and returns its exit code.
Future<int> run(List<String> arguments, StringSink out) => const RewriteCommand(
  name: 'uncontainer',
  description: 'Rewrites every Container into only the widgets it uses.',
  rewrite: uncontain,
).run(arguments, out);
