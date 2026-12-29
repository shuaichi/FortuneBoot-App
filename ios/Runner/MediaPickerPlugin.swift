import Flutter
import PhotosUI
import UIKit
import UniformTypeIdentifiers

/// iOS 原生零依赖「系统相册选图 (PHPickerViewController)」与「本地文档选取 (UIDocumentPickerViewController)」分流插件（`com.fortuneboot/media_picker`）。
final class FortuneMediaPickerPlugin: NSObject, FlutterPlugin, PHPickerViewControllerDelegate, UIDocumentPickerDelegate {
  static let channelName = "com.fortuneboot/media_picker"

  private var pendingResult: FlutterResult?
  private var activeMaxCount: Int = 1

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = FortuneMediaPickerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "pickImageFromGallery":
      let args = call.arguments as? [String: Any]
      let maxImages = max(1, min(10, (args?["maxImages"] as? Int) ?? 1))
      presentSystemPhotoGallery(maxImages: maxImages, result: result)
    case "pickDocumentFile":
      let args = call.arguments as? [String: Any]
      let maxFiles = max(1, min(10, (args?["maxFiles"] as? Int) ?? 10))
      presentSystemDocumentPicker(maxFiles: maxFiles, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func presentSystemPhotoGallery(maxImages: Int, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let hostVC = Self.topMostViewController() else {
        result([])
        return
      }
      self.cancelPendingIfNeeded()
      self.pendingResult = result
      self.activeMaxCount = maxImages

      var config = PHPickerConfiguration()
      config.filter = .images
      config.selectionLimit = maxImages
      config.preferredAssetRepresentationMode = .current

      let picker = PHPickerViewController(configuration: config)
      picker.delegate = self
      hostVC.present(picker, animated: true)
    }
  }

  private func presentSystemDocumentPicker(maxFiles: Int, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let hostVC = Self.topMostViewController() else {
        result([])
        return
      }
      self.cancelPendingIfNeeded()
      self.pendingResult = result
      self.activeMaxCount = maxFiles

      let supportedTypes: [UTType] = [
        .pdf,
        .image,
        .spreadsheet,
        .commaSeparatedText,
        .plainText,
        .archive,
        .zip,
        .data,
        .content,
      ]
      let picker = UIDocumentPickerViewController(
        forOpeningContentTypes: supportedTypes,
        asCopy: true
      )
      picker.delegate = self
      picker.allowsMultipleSelection = maxFiles > 1
      hostVC.present(picker, animated: true)
    }
  }

  private func cancelPendingIfNeeded() {
    if let old = pendingResult {
      pendingResult = nil
      old([])
    }
  }

  // MARK: - PHPickerViewControllerDelegate

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let reply = pendingResult else { return }
    pendingResult = nil

    if results.isEmpty {
      reply([])
      return
    }

    let limitedResults = Array(results.prefix(activeMaxCount))
    let group = DispatchGroup()
    let lock = NSLock()
    var collected: [(Int, [String: Any])] = []

    for (idx, item) in limitedResults.enumerated() {
      let provider = item.itemProvider
      let suggestedBase = (provider.suggestedName ?? "photo_\(Int(Date().timeIntervalSince1970))_\(idx)")
        .trimmingCharacters(in: .whitespacesAndNewlines)

      if provider.hasItemConformingToTypeIdentifier(UTType.png.identifier) {
        group.enter()
        provider.loadDataRepresentation(forTypeIdentifier: UTType.png.identifier) { data, _ in
          defer { group.leave() }
          if let rawData = data, !rawData.isEmpty {
            let cleanName = Self.ensureExtension(baseName: suggestedBase, ext: "png")
            let entry: [String: Any] = [
              "fileName": cleanName,
              "sizeBytes": rawData.count,
              "bytes": FlutterStandardTypedData(bytes: rawData),
              "mimeType": "image/png",
            ]
            lock.lock()
            collected.append((idx, entry))
            lock.unlock()
          }
        }
      } else if provider.canLoadObject(ofClass: UIImage.self) {
        group.enter()
        provider.loadObject(ofClass: UIImage.self) { object, _ in
          defer { group.leave() }
          guard let uiImage = object as? UIImage,
                let jpegData = uiImage.jpegData(compressionQuality: 0.90),
                !jpegData.isEmpty else {
            return
          }
          let cleanName = Self.ensureExtension(baseName: suggestedBase, ext: "jpg")
          let entry: [String: Any] = [
            "fileName": cleanName,
            "sizeBytes": jpegData.count,
            "bytes": FlutterStandardTypedData(bytes: jpegData),
            "mimeType": "image/jpeg",
          ]
          lock.lock()
          collected.append((idx, entry))
          lock.unlock()
        }
      } else if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
        group.enter()
        provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
          defer { group.leave() }
          guard let rawData = data, !rawData.isEmpty else { return }
          if let decoded = UIImage(data: rawData),
             let jpegData = decoded.jpegData(compressionQuality: 0.90) {
            let cleanName = Self.ensureExtension(baseName: suggestedBase, ext: "jpg")
            let entry: [String: Any] = [
              "fileName": cleanName,
              "sizeBytes": jpegData.count,
              "bytes": FlutterStandardTypedData(bytes: jpegData),
              "mimeType": "image/jpeg",
            ]
            lock.lock()
            collected.append((idx, entry))
            lock.unlock()
          }
        }
      }
    }

    group.notify(queue: .main) {
      let ordered = collected.sorted { $0.0 < $1.0 }.map { $0.1 }
      reply(ordered)
    }
  }

  // MARK: - UIDocumentPickerDelegate

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let reply = pendingResult else { return }
    pendingResult = nil

    var items: [[String: Any]] = []
    for url in urls.prefix(activeMaxCount) {
      let accessed = url.startAccessingSecurityScopedResource()
      defer {
        if accessed {
          url.stopAccessingSecurityScopedResource()
        }
      }
      if let data = try? Data(contentsOf: url), !data.isEmpty {
        let name = url.lastPathComponent.isEmpty ? "document.bin" : url.lastPathComponent
        items.append([
          "fileName": name,
          "sizeBytes": data.count,
          "bytes": FlutterStandardTypedData(bytes: data),
          "mimeType": Self.mimeTypeForExtension(url.pathExtension),
        ])
      }
    }
    reply(items)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard let reply = pendingResult else { return }
    pendingResult = nil
    reply([])
  }

  private static func ensureExtension(baseName: String, ext: String) -> String {
    let clean = baseName.isEmpty ? "photo" : baseName
    let lower = clean.lowercased()
    if lower.hasSuffix(".\(ext)") || (ext == "jpg" && lower.hasSuffix(".jpeg")) {
      return clean
    }
    if let dotRange = clean.range(of: ".", options: .backwards) {
      let stem = String(clean[..<dotRange.lowerBound])
      if !stem.isEmpty {
        return "\(stem).\(ext)"
      }
    }
    return "\(clean).\(ext)"
  }

  private static func mimeTypeForExtension(_ ext: String) -> String {
    switch ext.lowercased() {
    case "pdf": return "application/pdf"
    case "png": return "image/png"
    case "jpg", "jpeg": return "image/jpeg"
    case "gif": return "image/gif"
    case "webp": return "image/webp"
    case "bmp": return "image/bmp"
    case "xlsx": return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    case "xls": return "application/vnd.ms-excel"
    case "csv": return "text/csv"
    case "zip": return "application/zip"
    case "txt": return "text/plain"
    default: return "application/octet-stream"
    }
  }

  private static func topMostViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive }

    var rootVC: UIViewController?
    for scene in scenes {
      if let keyWin = scene.windows.first(where: { $0.isKeyWindow }) {
        rootVC = keyWin.rootViewController
        break
      }
      if let firstWin = scene.windows.first(where: { !$0.isHidden }) {
        rootVC = firstWin.rootViewController
      }
    }
    var current = rootVC
    while let presented = current?.presentedViewController {
      current = presented
    }
    return current
  }
}
