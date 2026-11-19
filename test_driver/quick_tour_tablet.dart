import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() async {
  final environment = Platform.environment;
  final adb = environment['TEMPLATES_TOUR_ADB']!;
  final device = environment['TEMPLATES_TOUR_TABLET']!;
  final selection = environment['TEMPLATES_TOUR_SCREENS']!;
  const app = 'com.achimsapps.templates';
  const path = 'code_cache/quick-tour-tablet.json';

  // Flutter has installed the APK and paused the isolate at startup. Android
  // clears code_cache on reinstall, so write the selection before resuming it.
  final writer = await Process.start(adb, [
    '-s',
    device,
    'shell',
    'run-as $app sh -c "mkdir -p code_cache && cat > $path"',
  ]);
  final printed = writer.stdout.drain<void>();
  final diagnostics = writer.stderr.transform(utf8.decoder).join();
  writer.stdin.write(selection);
  await writer.stdin.close();
  final status = await writer.exitCode;
  await printed;
  final errors = await diagnostics;
  if (status != 0) throw StateError('Could not write the tablet tour selection: $errors');

  final receipt = await Process.run(adb, ['-s', device, 'exec-out', 'run-as', app, 'cat', path]);
  if (receipt.exitCode != 0 || receipt.stdout != selection) {
    throw StateError('The Android tablet did not receive the requested screen selection.');
  }
  await integrationDriver(writeResponseOnFailure: true);
}
