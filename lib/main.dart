import 'package:flutter/widgets.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final PlatformPortRegistry ports = PlatformPortRegistry.createRuntime();
  final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
    ports: ports,
    scheduleOhosCompensationTimers: true,
  );
  final AppBootstrapResult bootstrap = await coordinator.bootstrap();
  runApp(FortuneApp.fromBootstrap(bootstrap));
}
