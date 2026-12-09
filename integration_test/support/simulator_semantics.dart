import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The iOS simulator always turns on semantics once the app's view appears. Waits for that before the first test,
/// so Flutter's end-of-test check doesn't count the platform's own semantics handle as one the test leaked.
void awaitSimulatorSemantics(IntegrationTestWidgetsFlutterBinding binding) {
  setUpAll(() async {
    if (defaultTargetPlatform != TargetPlatform.iOS || binding.platformDispatcher.semanticsEnabled) return;
    final ready = Completer<void>();
    final onChanged = binding.platformDispatcher.onSemanticsEnabledChanged;
    binding.platformDispatcher.onSemanticsEnabledChanged = () {
      onChanged?.call();
      if (binding.platformDispatcher.semanticsEnabled && !ready.isCompleted) ready.complete();
    };
    final semantics = binding.ensureSemantics();
    try {
      runApp(const SizedBox());
      binding.scheduleFrame();
      await binding.endOfFrame;
      await ready.future.timeout(const Duration(seconds: 10));
    } finally {
      semantics.dispose();
      binding.platformDispatcher.onSemanticsEnabledChanged = onChanged;
    }
  });
}
