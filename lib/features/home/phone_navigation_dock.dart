import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/ui/tokens.dart';

class PhoneNavigationDock extends StatefulWidget {
  const PhoneNavigationDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(destinations.length > 1);

  final List<({IconData icon, String label})> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<PhoneNavigationDock> createState() => _PhoneNavigationDockState();
}

class _PhoneNavigationDockState extends State<PhoneNavigationDock> {
  static const _pill = BorderRadius.all(
    Radius.circular(EizhuTokens.radiusPill),
  );
  static const _margin = EdgeInsets.fromLTRB(16, 6, 16, 12);
  static const _maxWidth = 352.0;
  static final _blur = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6);

  ui.FragmentShader? _shader;
  double? _dragPosition;
  int? _pendingIndex;

  @override
  void initState() {
    super.initState();
    if (ui.ImageFilter.isShaderFilterSupported) _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'assets/shaders/phone_dock.frag',
      );
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          context: ErrorDescription(
            'loading the phone navigation glass shader',
          ),
        ),
      );
    }
  }

  @override
  void didUpdateWidget(PhoneNavigationDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) _pendingIndex = null;
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() {
      _dragPosition = null;
      _pendingIndex = index == widget.selectedIndex ? null : index;
    });
    widget.onSelected(index);
  }

  ui.ImageFilter _glassFilter(MediaQueryData media, double height) {
    final shader = _shader;
    if (shader == null || media.highContrast) return _blur;

    final left = math.max(_margin.left, media.padding.left);
    final right = math.max(_margin.right, media.padding.right);
    final bottom = math.max(_margin.bottom, media.padding.bottom);
    final width = math.min(_maxWidth, media.size.width - left - right);
    final pixels = media.devicePixelRatio;

    // The engine sets the first two floats from the backdrop texture size.
    // Pass the capsule geometry in viewport pixels for the refraction.
    shader
      ..setFloat(2, media.size.width * pixels)
      ..setFloat(3, media.size.height * pixels)
      ..setFloat(4, (media.size.width + left - right) * 0.5 * pixels)
      ..setFloat(5, (media.size.height - bottom - height * 0.5) * pixels)
      ..setFloat(6, width * pixels)
      ..setFloat(7, height * pixels)
      ..setFloat(8, pixels);
    return ui.ImageFilter.shader(shader);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final palette = EizhuPalette.of(context);
    final dark = theme.brightness == Brightness.dark;
    final highContrast = media.highContrast;
    final height = 62.0 + math.max(0.0, media.textScaler.scale(11) - 11);
    final tint = palette.panel.withValues(alpha: dark ? 0.62 : 0.46);
    final glass = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.alphaBlend(
          Colors.white.withValues(alpha: dark ? 0.09 : 0.36),
          tint,
        ),
        tint,
        palette.elevated.withValues(alpha: dark ? 0.75 : 0.72),
      ],
      stops: const [0, 0.32, 1],
    );

    return SafeArea(
      top: false,
      minimum: _margin,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _pill,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(
                    alpha: dark ? 0.32 : 0.15,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: _pill,
              child: BackdropFilter(
                enabled: !highContrast,
                filter: _glassFilter(media, height),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: _pill,
                    color: highContrast ? palette.panel : null,
                    gradient: highContrast ? null : glass,
                    border: Border.all(
                      color: highContrast
                          ? palette.fg3
                          : Colors.white.withValues(alpha: dark ? 0.15 : 0.72),
                    ),
                  ),
                  child: SizedBox(
                    height: height,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: LayoutBuilder(builder: _buildTabs),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(BuildContext context, BoxConstraints constraints) {
    final theme = Theme.of(context);
    final palette = EizhuPalette.of(context);
    final dark = theme.brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context);
    final count = widget.destinations.length;
    final itemWidth = constraints.maxWidth / count;
    final position =
        _dragPosition ?? (_pendingIndex ?? widget.selectedIndex).toDouble();
    final dragging = _dragPosition != null;
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 260);

    void trackDrag(double x) {
      final offset = direction == TextDirection.rtl
          ? constraints.maxWidth - x
          : x;
      setState(() {
        _dragPosition = (offset / itemWidth - 0.5).clamp(0.0, count - 1.0);
      });
    }

    final lens = IgnorePointer(
      child: AnimatedAlign(
        duration: dragging ? Duration.zero : duration,
        curve: Curves.easeOutCubic,
        alignment: AlignmentDirectional(2 * position / (count - 1) - 1, 0),
        child: AnimatedScale(
          scale: dragging && !reduceMotion ? 1 : 0.94,
          duration: duration,
          child: Container(
            width: itemWidth,
            height: constraints.maxHeight,
            decoration: BoxDecoration(
              borderRadius: _pill,
              color: highContrast ? palette.active : null,
              gradient: highContrast
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: dark ? 0.18 : 0.69),
                        palette.accent.withValues(alpha: dark ? 0.26 : 0.16),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );

    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: (details) => trackDrag(details.localPosition.dx),
      onHorizontalDragUpdate: (details) => trackDrag(details.localPosition.dx),
      onHorizontalDragEnd: (_) {
        if (_dragPosition case final position?) _select(position.round());
      },
      onHorizontalDragCancel: () => setState(() => _dragPosition = null),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        role: ui.SemanticsRole.tabBar,
        child: Stack(
          fit: StackFit.expand,
          children: [
            lens,
            Material(
              type: MaterialType.transparency,
              child: Row(
                children: [
                  for (final (index, destination)
                      in widget.destinations.indexed)
                    Expanded(
                      child: _buildTab(
                        context,
                        index,
                        destination,
                        highlighted: position.round() == index,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(
    BuildContext context,
    int index,
    ({IconData icon, String label}) destination, {
    required bool highlighted,
  }) {
    final palette = EizhuPalette.of(context);
    final color = highlighted ? palette.fg : palette.fg3;
    return MergeSemantics(
      child: Semantics(
        role: ui.SemanticsRole.tab,
        selected: widget.selectedIndex == index,
        child: InkWell(
          borderRadius: _pill,
          onTap: () => _select(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(destination.icon, size: 21, color: color),
              const SizedBox(height: 3),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  height: 1.15,
                  color: color,
                  fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
