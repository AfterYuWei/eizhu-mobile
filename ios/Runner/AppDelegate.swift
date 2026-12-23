import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private var exportResult: FlutterResult?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let tabs = engineBridge.pluginRegistry.registrar(forPlugin: "EizhuHomeTabs") {
      tabs.register(HomeTabBarFactory(messenger: tabs.messenger()), withId: HomeTabBarFactory.name)
    }
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "EizhuFiles") else { return }
    let channel = FlutterMethodChannel(name: "eizhu/files", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "export" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.exportFile(call.arguments, result: result)
    }
  }

  private func exportFile(_ arguments: Any?, result: @escaping FlutterResult) {
    let fileManager = FileManager.default
    guard exportResult == nil,
          let arguments = arguments as? [String: Any],
          let path = arguments["source"] as? String else {
      result(FlutterError(code: "busy", message: "File export is unavailable", details: nil))
      return
    }
    let source = URL(fileURLWithPath: path).resolvingSymlinksInPath()
    let folder = source.deletingLastPathComponent()
    guard folder.deletingLastPathComponent().path == fileManager.temporaryDirectory.resolvingSymlinksInPath().path,
          folder.lastPathComponent.hasPrefix("eizhu-sftp-"), fileManager.isReadableFile(atPath: source.path),
          let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
          var presenter = scene.windows.first(where: \.isKeyWindow)?.rootViewController else {
      result(FlutterError(code: "export", message: "Could not open the file picker", details: nil))
      return
    }
    while let presented = presenter.presentedViewController { presenter = presented }
    let picker: UIDocumentPickerViewController
    if #available(iOS 14.0, *) {
      picker = UIDocumentPickerViewController(forExporting: [source], asCopy: true)
    } else {
      picker = UIDocumentPickerViewController(url: source, in: .exportToService)
    }
    exportResult = result
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let result = exportResult
    exportResult = nil
    result?(urls.first.map { "\($0.deletingLastPathComponent().lastPathComponent) / \($0.lastPathComponent)" })
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let result = exportResult
    exportResult = nil
    result?(nil)
  }
}
