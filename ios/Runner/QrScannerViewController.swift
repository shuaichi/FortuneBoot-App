import AVFoundation
import CoreImage
import Flutter
import PhotosUI
import UIKit

/// Apple 系统内置框架（`AVFoundation` + `PhotosUI` + `CoreImage`）零第三方依赖二维码扫码与相册识码插件。
public final class FortuneQrScannerPlugin: NSObject, FlutterPlugin {
  public static let channelName = "com.fortuneboot/qr_scanner"

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = FortuneQrScannerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "scanQrFromCamera":
      DispatchQueue.main.async {
        guard let presenter = Self.topMostViewController() else {
          result(["unsupported": true, "errorMessage": "No active UIWindowScene presenter"])
          return
        }
        let scannerVC = QrScannerViewController { payload in
          result(payload)
        }
        scannerVC.modalPresentationStyle = .fullScreen
        presenter.present(scannerVC, animated: true)
      }
    case "decodeQrFromImageBytes":
      guard let args = call.arguments as? [String: Any],
            let typedData = args["bytes"] as? FlutterStandardTypedData,
            !typedData.data.isEmpty
      else {
        result(["noQrFound": true])
        return
      }
      let data = typedData.data
      DispatchQueue.global(qos: .userInitiated).async {
        let decoded = Self.decodeQrPayload(from: data)
        DispatchQueue.main.async {
          if let text = decoded, !text.isEmpty {
            result(["rawValue": text])
          } else {
            result(["noQrFound": true])
          }
        }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func decodeQrPayload(from imageData: Data) -> String? {
    guard let ciImage = CIImage(data: imageData) else {
      return nil
    }
    let detector = CIDetector(
      ofType: CIDetectorTypeQRCode,
      context: nil,
      options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
    )
    if let direct = firstQrMessage(in: ciImage, using: detector) {
      return direct
    }
    if let invertFilter = CIFilter(name: "CIColorInvert") {
      invertFilter.setValue(ciImage, forKey: kCIInputImageKey)
      if let invertedImage = invertFilter.outputImage,
         let invertedMatch = firstQrMessage(in: invertedImage, using: detector)
      {
        return invertedMatch
      }
    }
    return nil
  }

  private static func firstQrMessage(in image: CIImage, using detector: CIDetector?) -> String? {
    guard let features = detector?.features(in: image) else {
      return nil
    }
    for case let qrFeature as CIQRCodeFeature in features {
      if let msg = qrFeature.messageString?.trimmingCharacters(in: .whitespacesAndNewlines),
         !msg.isEmpty
      {
        return msg
      }
    }
    return nil
  }

  private static func topMostViewController() -> UIViewController? {
    let windowScenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive }
    let keyWindow = windowScenes
      .flatMap { $0.windows }
      .first(where: { $0.isKeyWindow }) ?? windowScenes.flatMap { $0.windows }.first
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}

/// 原生全屏 Apple HIG 取景扫码视图控制器（支持手电筒、相册选码与圆角取景框）。
final class QrScannerViewController:
  UIViewController,
  AVCaptureMetadataOutputObjectsDelegate,
  PHPickerViewControllerDelegate
{
  private let onComplete: ([String: Any]) -> Void
  private let captureSession = AVCaptureSession()
  private let sessionQueue = DispatchQueue(label: "com.fortuneboot.qr_capture_queue")

  private var previewLayer: AVCaptureVideoPreviewLayer?
  private var overlayMaskLayer = CAShapeLayer()
  private var overlayFrameLayer = CAShapeLayer()
  private var overlayAccentLayer = CAShapeLayer()

  private let statusLabel = UILabel()
  private let torchButton = UIButton(type: .system)
  private var hasDelivered = false
  private var torchOn = false

  init(onComplete: @escaping ([String: Any]) -> Void) {
    self.onComplete = onComplete
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    setupOverlayAndControls()
    requestCameraAndStartIfAvailable()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    previewLayer?.frame = view.bounds
    updateViewfinderPaths()
  }

  override func viewWillDisappear(_ animated: Bool) {
    super.viewWillDisappear(animated)
    stopCaptureSession()
  }

  private func setupOverlayAndControls() {
    overlayMaskLayer.fillRule = .evenOdd
    overlayMaskLayer.fillColor = UIColor.black.withAlphaComponent(0.56).cgColor
    view.layer.addSublayer(overlayMaskLayer)

    overlayFrameLayer.fillColor = UIColor.clear.cgColor
    overlayFrameLayer.strokeColor = UIColor.white.withAlphaComponent(0.86).cgColor
    overlayFrameLayer.lineWidth = 2.0
    view.layer.addSublayer(overlayFrameLayer)

    overlayAccentLayer.fillColor = UIColor.clear.cgColor
    overlayAccentLayer.strokeColor = UIColor.systemBlue.cgColor
    overlayAccentLayer.lineWidth = 4.0
    overlayAccentLayer.lineCap = .round
    view.layer.addSublayer(overlayAccentLayer)

    let closeButton = makePillButton(title: "✕ 关闭")
    closeButton.addTarget(self, action: #selector(didTapClose), for: .touchUpInside)

    let albumButton = makePillButton(title: "相册选码")
    albumButton.addTarget(self, action: #selector(didTapAlbum), for: .touchUpInside)

    torchButton.setTitle("开启手电筒", for: .normal)
    stylePillButton(torchButton)
    torchButton.addTarget(self, action: #selector(didTapTorch), for: .touchUpInside)
    torchButton.isHidden = !(AVCaptureDevice.default(for: .video)?.hasTorch ?? false)

    statusLabel.text = "将好记服务器配对二维码放入框内即可自动识别"
    statusLabel.textColor = .white
    statusLabel.font = .systemFont(ofSize: 14, weight: .medium)
    statusLabel.textAlignment = .center
    statusLabel.numberOfLines = 2
    statusLabel.translatesAutoresizingMaskIntoConstraints = false

    view.addSubview(closeButton)
    view.addSubview(albumButton)
    view.addSubview(statusLabel)
    view.addSubview(torchButton)

    let safe = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      closeButton.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
      closeButton.topAnchor.constraint(equalTo: safe.topAnchor, constant: 12),
      closeButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
      closeButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 92),

      albumButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -16),
      albumButton.topAnchor.constraint(equalTo: safe.topAnchor, constant: 12),
      albumButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
      albumButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 96),

      torchButton.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
      torchButton.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -28),
      torchButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 46),
      torchButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 124),

      statusLabel.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 24),
      statusLabel.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -24),
      statusLabel.bottomAnchor.constraint(equalTo: torchButton.topAnchor, constant: -18),
    ])
  }

  private func makePillButton(title: String) -> UIButton {
    let button = UIButton(type: .system)
    button.setTitle(title, for: .normal)
    stylePillButton(button)
    return button
  }

  private func stylePillButton(_ button: UIButton) {
    button.setTitleColor(.white, for: .normal)
    button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
    button.backgroundColor = UIColor(white: 0.12, alpha: 0.72)
    button.layer.cornerRadius = 22
    button.layer.borderWidth = 1
    button.layer.borderColor = UIColor.white.withAlphaComponent(0.32).cgColor
    button.contentEdgeInsets = UIEdgeInsets(top: 10, left: 18, bottom: 10, right: 18)
    button.translatesAutoresizingMaskIntoConstraints = false
  }

  private func updateViewfinderPaths() {
    let bounds = view.bounds
    let side = min(bounds.width, bounds.height) * 0.66
    let rect = CGRect(
      x: (bounds.width - side) / 2.0,
      y: (bounds.height - side) * 0.44,
      width: side,
      height: side
    )
    let radius: CGFloat = 24.0

    let maskPath = UIBezierPath(rect: bounds)
    let cutoutPath = UIBezierPath(roundedRect: rect, cornerRadius: radius)
    maskPath.append(cutoutPath)
    overlayMaskLayer.path = maskPath.cgPath
    overlayFrameLayer.path = cutoutPath.cgPath

    let accent = UIBezierPath()
    let len: CGFloat = 26.0
    accent.move(to: CGPoint(x: rect.minX, y: rect.minY + radius + len))
    accent.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
    accent.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
    accent.addLine(to: CGPoint(x: rect.minX + radius + len, y: rect.minY))

    accent.move(to: CGPoint(x: rect.maxX, y: rect.minY + radius + len))
    accent.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + radius))
    accent.move(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
    accent.addLine(to: CGPoint(x: rect.maxX - radius - len, y: rect.minY))

    accent.move(to: CGPoint(x: rect.minX, y: rect.maxY - radius - len))
    accent.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - radius))
    accent.move(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
    accent.addLine(to: CGPoint(x: rect.minX + radius + len, y: rect.maxY))

    accent.move(to: CGPoint(x: rect.maxX, y: rect.maxY - radius - len))
    accent.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
    accent.move(to: CGPoint(x: rect.maxX - radius, y: rect.maxY))
    accent.addLine(to: CGPoint(x: rect.maxX - radius - len, y: rect.maxY))
    overlayAccentLayer.path = accent.cgPath
  }

  private func requestCameraAndStartIfAvailable() {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      configureAndStartCaptureSession()
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
        DispatchQueue.main.async {
          if granted {
            self?.configureAndStartCaptureSession()
          } else {
            self?.statusLabel.text = "未授予相机权限，可点击右上角「相册选码」识别二维码截图"
          }
        }
      }
    case .denied, .restricted:
      statusLabel.text = "未授予相机权限，可点击右上角「相册选码」识别二维码截图"
    @unknown default:
      break
    }
  }

  private func configureAndStartCaptureSession() {
    guard let videoDevice = AVCaptureDevice.default(for: .video),
          let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
          captureSession.canAddInput(videoInput)
    else {
      statusLabel.text = "当前设备无可用摄像头，请点击右上角「相册选码」"
      return
    }

    captureSession.beginConfiguration()
    captureSession.addInput(videoInput)

    let metadataOutput = AVCaptureMetadataOutput()
    if captureSession.canAddOutput(metadataOutput) {
      captureSession.addOutput(metadataOutput)
      metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
      if metadataOutput.availableMetadataObjectTypes.contains(.qr) {
        metadataOutput.metadataObjectTypes = [.qr]
      }
    }
    captureSession.commitConfiguration()

    let layer = AVCaptureVideoPreviewLayer(session: captureSession)
    layer.videoGravity = .resizeAspectFill
    layer.frame = view.bounds
    view.layer.insertSublayer(layer, at: 0)
    previewLayer = layer

    sessionQueue.async { [weak self] in
      self?.captureSession.startRunning()
    }
  }

  private func stopCaptureSession() {
    sessionQueue.async { [weak self] in
      guard let self else { return }
      if self.captureSession.isRunning {
        self.captureSession.stopRunning()
      }
    }
  }

  func metadataOutput(
    _ output: AVCaptureMetadataOutput,
    didOutput metadataObjects: [AVMetadataObject],
    from connection: AVCaptureConnection
  ) {
    guard !hasDelivered else { return }
    for case let readable as AVMetadataMachineReadableCodeObject in metadataObjects
      where readable.type == .qr
    {
      if let value = readable.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
         !value.isEmpty
      {
        deliverAndDismiss(["rawValue": value])
        return
      }
    }
  }

  @objc private func didTapClose() {
    let denied = AVCaptureDevice.authorizationStatus(for: .video) == .denied ||
      AVCaptureDevice.authorizationStatus(for: .video) == .restricted
    if denied {
      deliverAndDismiss(["permissionDenied": true])
    } else {
      deliverAndDismiss(["cancelled": true])
    }
  }

  @objc private func didTapTorch() {
    guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
    do {
      try device.lockForConfiguration()
      torchOn.toggle()
      device.torchMode = torchOn ? .on : .off
      device.unlockForConfiguration()
      torchButton.setTitle(torchOn ? "关闭手电筒" : "开启手电筒", for: .normal)
    } catch {
      // 忽略手电筒硬件占用异常
    }
  }

  @objc private func didTapAlbum() {
    var config = PHPickerConfiguration()
    config.filter = .images
    config.selectionLimit = 1
    let picker = PHPickerViewController(configuration: config)
    picker.delegate = self
    present(picker, animated: true)
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let provider = results.first?.itemProvider,
          provider.canLoadObject(ofClass: UIImage.self)
    else {
      return
    }
    provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
      guard let image = object as? UIImage,
            let pngData = image.pngData()
      else {
        DispatchQueue.main.async {
          self?.statusLabel.text = "所选图片无法读取，请重新选择清晰的二维码截图"
        }
        return
      }
      let decoded = FortuneQrScannerPlugin.decodeQrPayload(from: pngData)
      DispatchQueue.main.async {
        if let text = decoded, !text.isEmpty {
          self?.deliverAndDismiss(["rawValue": text])
        } else {
          self?.statusLabel.text = "所选图片中未识别到有效二维码，请重试或对准二维码扫描"
        }
      }
    }
  }

  private func deliverAndDismiss(_ payload: [String: Any]) {
    guard !hasDelivered else { return }
    hasDelivered = true
    stopCaptureSession()
    dismiss(animated: true) { [onComplete] in
      onComplete(payload)
    }
  }
}
