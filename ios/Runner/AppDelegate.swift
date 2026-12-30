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
    if let updaterRegistrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "FortuneAppUpdaterPlugin"
    ) {
      FortuneAppUpdaterPlugin.register(with: updaterRegistrar)
    }
  }
}

/// 【工程约束 / 防误报】UI-P12 iOS 零第三方依赖应用商店与官方 HTTPS 下载页跳转通道：
/// 严格仅放行 `itms-apps://` 与 `https://` 白名单协议，调用 `UIApplication.shared.open` 原生拉起 App Store。
final class FortuneAppUpdaterPlugin: NSObject, FlutterPlugin {
  static let channelName = "com.fortuneboot/app_updater"
  private static let allowedSchemes: Set<String> = ["itms-apps", "https"]

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = FortuneAppUpdaterPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "openExternalStoreOrUrl":
      let args = call.arguments as? [String: Any]
      let rawUrl = (args?["url"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      openWhitelistedExternalUrl(rawUrl, result: result)
    case "getApkDownloadCachePath":
      result(nil)
    case "installAndroidApk":
      result(false)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func openWhitelistedExternalUrl(_ rawUrl: String, result: @escaping FlutterResult) {
    guard
      !rawUrl.isEmpty,
      !rawUrl.lowercased().contains("idxxxxxxxx"),
      let targetUrl = URL(string: rawUrl),
      let scheme = targetUrl.scheme?.lowercased(),
      Self.allowedSchemes.contains(scheme),
      let host = targetUrl.host,
      !host.isEmpty,
      targetUrl.user == nil,
      targetUrl.password == nil
    else {
      result(false)
      return
    }

    DispatchQueue.main.async {
      UIApplication.shared.open(targetUrl, options: [:]) { opened in
        result(opened)
      }
    }
  }
}
