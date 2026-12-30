import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private var exportResult: FlutterResult?
  private var pickResult: FlutterResult?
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
      switch call.method {
      case "export":
        self?.exportFile(call.arguments, result: result)
      case "pick":
        self?.pickFile(result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func topViewController() -> UIViewController? {
    guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
      .first(where: { $0.activationState == .foregroundActive }),
      var presenter = scene.windows.first(where: \.isKeyWindow)?.rootViewController else {
      return nil
    }
    while let presented = presenter.presentedViewController { presenter = presented }
    return presenter
  }

  private func exportFile(_ arguments: Any?, result: @escaping FlutterResult) {
    let fileManager = FileManager.default
    guard exportResult == nil, pickResult == nil,
          let arguments = arguments as? [String: Any],
          let path = arguments["source"] as? String else {
      result(FlutterError(code: "busy", message: "File export is unavailable", details: nil))
      return
    }
    let source = URL(fileURLWithPath: path).resolvingSymlinksInPath()
    let folder = source.deletingLastPathComponent()
    let folderName = folder.lastPathComponent
    guard folder.deletingLastPathComponent().path == fileManager.temporaryDirectory.resolvingSymlinksInPath().path,
          (folderName.hasPrefix("eizhu-sftp-") || folderName.hasPrefix("eizhu-export-")),
          fileManager.isReadableFile(atPath: source.path),
          let presenter = topViewController() else {
      result(FlutterError(code: "export", message: "Could not open the file picker", details: nil))
      return
    }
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

  private func pickFile(result: @escaping FlutterResult) {
    guard exportResult == nil, pickResult == nil,
          let presenter = topViewController() else {
      result(FlutterError(code: "busy", message: "File picker is unavailable", details: nil))
      return
    }
    let picker: UIDocumentPickerViewController
    if #available(iOS 14.0, *) {
      picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
    } else {
      picker = UIDocumentPickerViewController(documentTypes: ["public.item"], in: .import)
    }
    picker.allowsMultipleSelection = false
    pickResult = result
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    if let result = exportResult {
      exportResult = nil
      result(urls.first.map { "\($0.deletingLastPathComponent().lastPathComponent) / \($0.lastPathComponent)" })
      return
    }
    if let result = pickResult {
      pickResult = nil
      guard let url = urls.first else {
        result(nil)
        return
      }
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      do {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("eizhu-import-\(UUID().uuidString)")
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let safeName = url.lastPathComponent.isEmpty ? "file" : url.lastPathComponent
        let dest = tempDir.appendingPathComponent(safeName)
        try fm.copyItem(at: url, to: dest)
        result(["path": dest.path, "name": safeName])
      } catch {
        result(FlutterError(code: "pick", message: "Could not read selected file", details: nil))
      }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    if let result = exportResult {
      exportResult = nil
      result(nil)
    }
    if let result = pickResult {
      pickResult = nil
      result(nil)
    }
  }
}
