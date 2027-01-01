import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/telemetry/telemetry_counter_accumulator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final FlutterExceptionHandler? prevFlutterOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    TelemetryCounterAccumulator.record(TelemetryEventKeys.uncaughtErrorCount);
    prevFlutterOnError?.call(details);
  };
  final ErrorCallback? prevPlatformOnError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    TelemetryCounterAccumulator.record(TelemetryEventKeys.uncaughtErrorCount);
    if (prevPlatformOnError != null) {
      return prevPlatformOnError(error, stack);
    }
    return false;
  };

  final PlatformPortRegistry ports = PlatformPortRegistry.createRuntime();
  final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
    ports: ports,
    scheduleOhosCompensationTimers: true,
    allowDebugLoopbackHttp: kIsNonReleaseDebugBuild,
  );
  final AppBootstrapResult bootstrap = await coordinator.bootstrap();
  runApp(FortuneApp.fromBootstrap(bootstrap));
}
