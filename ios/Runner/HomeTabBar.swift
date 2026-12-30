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

private final class HomeTabBarContainerView: UIView {
  let bar: UITabBar
  private let topInset: CGFloat

  init(frame: CGRect, bar: UITabBar, topInset: CGFloat) {
    self.bar = bar
    self.topInset = topInset
    super.init(frame: frame)
    backgroundColor = .clear
    // 裁切在容器边界内（顶部已预留阴影空间），避免 iOS 26 UITabBar 的
    // 液态玻璃阴影溢出 UiKitView 边界并渗到上层 Flutter 底部弹层上。
    clipsToBounds = true
    addSubview(bar)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    let available = max(0, bounds.height - topInset)
    // 使用 UITabBar 系统原生高度（sizeThatFits），避免容器偏高时把胶囊纵向拉长、
    // 导致图标与文字之间被拉出过大间距。
    let fitted = bar.sizeThatFits(
      CGSize(width: bounds.width, height: .greatestFiniteMagnitude)
    ).height
    let barHeight = fitted > 0 ? min(fitted, available) : available
    bar.frame = CGRect(
      x: 0,
      y: bounds.height - barHeight,
      width: bounds.width,
      height: barHeight
    )
  }

  override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
    // 顶部预留的阴影透明区不拦截触摸事件，透传给下方列表/FAB。
    bar.frame.contains(point)
  }
}

private final class HomeTabBar: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container: HomeTabBarContainerView
  private let bar: UITabBar
  private let channel: FlutterMethodChannel

  init(frame: CGRect, configuration: [String: Any], channel: FlutterMethodChannel) {
    let topInset = (configuration["topInset"] as? NSNumber)?.doubleValue ?? 0
    bar = UITabBar(frame: .zero)
    container = HomeTabBarContainerView(
      frame: frame,
      bar: bar,
      topInset: CGFloat(topInset)
    )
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

  func view() -> UIView { container }

  private func update(_ state: [String: Any]) {
    bar.overrideUserInterfaceStyle = state["dark"] as? Bool == true ? .dark : .light
    if let labels = state["labels"] as? [String], let items = bar.items, labels.count == items.count {
      for (item, label) in zip(items, labels) where item.title != label {
        item.title = label
      }
    }
    guard let index = state["selectedIndex"] as? Int, let items = bar.items,
          items.indices.contains(index), bar.selectedItem !== items[index] else { return }
    bar.selectedItem = items[index]
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    guard let index = tabBar.items?.firstIndex(of: item) else { return }
    channel.invokeMethod("select", arguments: index)
  }
}
