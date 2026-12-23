import Flutter
import UIKit

final class HomeTabBarFactory: NSObject, FlutterPlatformViewFactory {
  static let name = "eizhu/home_tabs"
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    HomeTabBar(
      frame: frame, configuration: args as? [String: Any] ?? [:],
      channel: FlutterMethodChannel(name: "\(Self.name)/\(viewId)", binaryMessenger: messenger)
    )
  }
}

private final class HomeTabBar: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let bar: UITabBar
  private let channel: FlutterMethodChannel

  init(frame: CGRect, configuration: [String: Any], channel: FlutterMethodChannel) {
    bar = UITabBar(frame: frame)
    self.channel = channel
    super.init()

    let symbols = ["server.rack", "terminal", "key", "gearshape"]
    let labels = configuration["labels"] as? [String] ?? []
    bar.items = zip(labels, symbols).map { label, symbol in
      UITabBarItem(
        title: label, image: UIImage(systemName: symbol),
        selectedImage: symbol == "server.rack" ? nil : UIImage(systemName: symbol + ".fill")
      )
    }
    bar.tintColor = .label
    bar.delegate = self
    update(configuration)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let state = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.update(state)
      result(nil)
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { bar }

  private func update(_ state: [String: Any]) {
    bar.overrideUserInterfaceStyle = state["dark"] as? Bool == true ? .dark : .light
    guard let index = state["selectedIndex"] as? Int, let items = bar.items,
          items.indices.contains(index), bar.selectedItem !== items[index] else { return }
    bar.selectedItem = items[index]
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    guard let index = tabBar.items?.firstIndex(of: item) else { return }
    channel.invokeMethod("select", arguments: index)
  }
}
