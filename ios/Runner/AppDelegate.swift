import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, @preconcurrency FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let qrRegistrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "FortuneQrScannerPlugin"
    ) {
      FortuneQrScannerPlugin.register(with: qrRegistrar)
    }
    if let mediaRegistrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "FortuneMediaPickerPlugin"
    ) {
      FortuneMediaPickerPlugin.register(with: mediaRegistrar)
    }
  }
}
