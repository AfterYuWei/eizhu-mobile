import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class IosHomeTabBar extends StatefulWidget {
  const IosHomeTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    required this.brightness,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Brightness brightness;

  @override
  State<IosHomeTabBar> createState() => _IosHomeTabBarState();
}

class _IosHomeTabBarState extends State<IosHomeTabBar> {
  static const _viewType = 'eizhu/home_tabs';
  MethodChannel? _channel;

  Map<String, Object> get _state => {
    'selectedIndex': widget.selectedIndex,
    'dark': widget.brightness == Brightness.dark,
  };

  void _connect(int id) {
    if (!mounted) return;
    _channel = MethodChannel('$_viewType/$id')
      ..setMethodCallHandler((call) async {
        if (call.method == 'select' && call.arguments is int) {
          final int index = call.arguments;
          if (index >= 0 && index < widget.labels.length) {
            widget.onSelected(index);
          }
        }
      })
      ..invokeMethod<void>('update', _state);
  }

  @override
  void didUpdateWidget(IosHomeTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.brightness != widget.brightness) {
      _channel?.invokeMethod<void>('update', _state);
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 66 + MediaQuery.viewPaddingOf(context).bottom,
    child: UiKitView(
      viewType: _viewType,
      creationParamsCodec: const StandardMessageCodec(),
      creationParams: {..._state, 'labels': widget.labels},
      onPlatformViewCreated: _connect,
    ),
  );
}
