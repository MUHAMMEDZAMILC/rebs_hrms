import 'dart:io';

import 'package:args/args.dart';
import 'package:rebs_mock_server/rebs_mock_server.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'host',
      defaultsTo: '127.0.0.1',
      help: 'Use 0.0.0.0 to let a phone on the same Wi-Fi connect.',
    )
    ..addOption('port', defaultsTo: '8080')
    ..addOption(
      'scenario',
      defaultsTo: Scenario.success.id,
      allowed: Scenario.values.map((s) => s.id),
    )
    ..addFlag('help', abbr: 'h', negatable: false);

  final ArgResults options;
  final int port;
  try {
    options = parser.parse(arguments);
    port = int.parse(options.option('port')!);
  } on FormatException catch (e) {
    stderr.writeln('${e.message}\n\n${parser.usage}');
    exitCode = 64;
    return;
  }
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }

  final mock = MockServer(log: stdout.writeln)
    ..scenario = Scenario.byId(options.option('scenario'))!;
  final server = await mock.serve(host: options.option('host')!, port: port);
  stdout.writeln(
    'REBS mock API on http://${server.address.host}:${server.port}  [${mock.scenario.id}]',
  );
}
