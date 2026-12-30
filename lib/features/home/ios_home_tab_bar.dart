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

  Map<String, Object> _state({bool includeLabels = false}) => {
    'selectedIndex': widget.selectedIndex,
    'dark': widget.brightness == Brightness.dark,
    if (includeLabels) 'labels': widget.labels,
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
      ..invokeMethod<void>('update', _state());
  }

  @override
  void didUpdateWidget(IosHomeTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final labelsChanged =
        oldWidget.labels.length != widget.labels.length ||
        [
          for (var i = 0; i < widget.labels.length; i++)
            oldWidget.labels[i] != widget.labels[i],
        ].any((changed) => changed);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.brightness != widget.brightness ||
        labelsChanged) {
      _channel?.invokeMethod<void>(
        'update',
        _state(includeLabels: labelsChanged),
      );
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  static const double _shadowHeadroom = 32;

  @override
  Widget build(BuildContext context) {
    final barHeight = 56 + MediaQuery.viewPaddingOf(context).bottom;
    final viewHeight = barHeight + _shadowHeadroom;
    return SizedBox(
      height: barHeight,
      child: OverflowBox(
        minHeight: viewHeight,
        maxHeight: viewHeight,
        alignment: Alignment.bottomCenter,
        child: UiKitView(
          viewType: _viewType,
          creationParamsCodec: const StandardMessageCodec(),
          creationParams: {
            ..._state(),
            'labels': widget.labels,
            'topInset': _shadowHeadroom,
          },
          onPlatformViewCreated: _connect,
        ),
      ),
    );
  }
}
