import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../core/ui/tokens.dart';

const _capsule = RoundedSuperellipseBorder(
  borderRadius: BorderRadius.all(Radius.circular(1000)),
);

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

class _PhoneNavigationDockState extends State<PhoneNavigationDock>
    with TickerProviderStateMixin {
  static const _margin = EdgeInsets.fromLTRB(21, 8, 21, 21);
  static const _maxWidth = 360.0;
  static const _labelSize = 10.0;
  static const _tabInset = 4.0;
  static final _spring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 400),
    bounce: 0.15,
  );
  static final _pressSpring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 250),
    bounce: 0.12,
  );
  static final _blur = ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5);
  static final _identity = ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0);

  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );
  late final _lift = AnimationController.unbounded(vsync: this);
  late final _stretch = AnimationController.unbounded(vsync: this);
  late final _motion = Listenable.merge([_position, _lift, _stretch]);

  ui.FragmentShader? _backdropShader;
  ui.FragmentShader? _tabShader;
  int? _pointer;
  int? _focusedIndex;
  double _target = 0;
  int _pressedIndex = 0;
  double _originX = 0;
  bool _dragging = false;
  VelocityTracker? _velocity;

  int get _lastIndex => widget.destinations.length - 1;

  @override
  void initState() {
    super.initState();
    _target = widget.selectedIndex.toDouble();
    if (ui.ImageFilter.isShaderFilterSupported) _loadShaders();
  }

  Future<void> _loadShaders() async {
    try {
      final programs = await Future.wait([
        ui.FragmentProgram.fromAsset('assets/shaders/phone_dock.frag'),
        ui.FragmentProgram.fromAsset('assets/shaders/phone_dock_tabs.frag'),
      ]);
      if (!mounted) return;
      setState(() {
        _backdropShader = programs[0].fragmentShader();
        _tabShader = programs[1].fragmentShader();
      });
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          context: ErrorDescription(
            'loading the phone navigation glass shaders',
          ),
        ),
      );
    }
  }

  @override
  void didUpdateWidget(PhoneNavigationDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex && _pointer == null) {
      _moveTo(widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    _position.dispose();
    _lift.dispose();
    _stretch.dispose();
    _backdropShader?.dispose();
    _tabShader?.dispose();
    super.dispose();
  }

  void _animate(
    AnimationController controller,
    double target,
    SpringDescription spring,
  ) {
    if (MediaQuery.disableAnimationsOf(context) || controller.value == target) {
      controller.value = target;
    } else {
      controller.animateWith(
        SpringSimulation(spring, controller.value, target, controller.velocity),
      );
    }
  }

  void _moveTo(int index) {
    final target = index.toDouble();
    if (_target == target && _position.isAnimating) return;
    _target = target;
    _animate(_position, target, _spring);
  }

  void _select(int index) {
    _moveTo(index);
    if (index != widget.selectedIndex) widget.onSelected(index);
  }

  void _release({required bool commit, required int index}) {
    _pointer = null;
    _dragging = false;
    _velocity = null;
    _animate(_stretch, 0, _spring);
    _animate(_lift, 0, _pressSpring);
    if (commit) {
      _select(index);
    } else {
      _moveTo(widget.selectedIndex);
    }
  }

  ui.ImageFilter _glassFilter(
    MediaQueryData media,
    Rect bar,
    Rect lens,
    double lift,
    bool dark,
  ) {
    final shader = _backdropShader;
    if (shader == null || media.highContrast) return _blur;

    // The backdrop texture covers the viewport on Impeller. Supply the two
    // capsule bounds in physical pixels so each bends only its own backdrop.
    final pixels = media.devicePixelRatio;
    shader
      ..setFloat(2, media.size.width * pixels)
      ..setFloat(3, media.size.height * pixels)
      ..setFloat(4, bar.center.dx * pixels)
      ..setFloat(5, bar.center.dy * pixels)
      ..setFloat(6, bar.width * pixels)
      ..setFloat(7, bar.height * pixels)
      ..setFloat(8, lens.center.dx * pixels)
      ..setFloat(9, lens.center.dy * pixels)
      ..setFloat(10, lens.width * pixels)
      ..setFloat(11, lens.height * pixels)
      ..setFloat(12, pixels)
      ..setFloat(13, lift)
      ..setFloat(14, dark ? 1 : 0);
    return ui.ImageFilter.shader(shader);
  }

  ui.ImageFilter? _tabFilter(Size size, Rect lens, double lift) {
    final shader = _tabShader;
    if (shader == null || lift <= 0.01) return null;

    shader
      ..setFloat(2, size.width)
      ..setFloat(3, size.height)
      ..setFloat(4, lens.center.dx)
      ..setFloat(5, lens.center.dy)
      ..setFloat(6, lens.width)
      ..setFloat(7, lens.height)
      ..setFloat(8, lift);
    return ui.ImageFilter.shader(shader);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height =
        62.0 + math.max(0.0, media.textScaler.scale(_labelSize) - _labelSize);
    final left = math.max(_margin.left, media.padding.left);
    final right = math.max(_margin.right, media.padding.right);
    final bottom = math.max(_margin.bottom, media.padding.bottom);
    final palette = EizhuPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = media.disableAnimations;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final direction = rtl ? -1.0 : 1.0;

    return SafeArea(
      top: false,
      minimum: _margin,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: SizedBox(
            height: height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final count = widget.destinations.length;
                final innerWidth = width - 2 * _tabInset;
                final preferredPitch = (innerWidth - 2 * _tabInset) / count;
                final restingLensWidth = math.min(
                  width / 2,
                  math.max(84.0, preferredPitch + 2 * _tabInset),
                );
                // Space the tab centers so the resting lens leaves _tabInset
                // at either end, even when its minimum width is in effect.
                final pitch = (innerWidth - restingLensWidth) / _lastIndex;
                final itemInset = (width - count * pitch) / 2;
                final origin = Offset(
                  (media.size.width + left - right - width) / 2,
                  media.size.height - bottom - height,
                );

                double positionAt(double x) {
                  final start = rtl ? width - x : x;
                  return (start - itemInset) / pitch - 0.5;
                }

                int tabAt(double position) =>
                    position.round().clamp(0, _lastIndex);

                return Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    if (_pointer != null ||
                        event.buttons & kPrimaryButton == 0) {
                      return;
                    }
                    _pointer = event.pointer;
                    _originX = event.localPosition.dx;
                    _velocity = VelocityTracker.withKind(event.kind)
                      ..addPosition(event.timeStamp, event.position);
                    _pressedIndex = tabAt(positionAt(_originX));
                    _moveTo(_pressedIndex);
                    if (!reduceMotion && !media.highContrast) {
                      _animate(_lift, 1, _pressSpring);
                    }
                  },
                  onPointerMove: (event) {
                    if (_pointer != event.pointer) return;
                    _velocity?.addPosition(event.timeStamp, event.position);
                    final x = event.localPosition.dx;
                    if (!_dragging && (x - _originX).abs() < kTouchSlop) return;
                    _dragging = true;

                    final raw = positionAt(x);
                    final limit = raw.clamp(0.0, _lastIndex.toDouble());
                    final beyondEnd = raw - limit;
                    final pull = 0.18 * beyondEnd / (0.35 + beyondEnd.abs());
                    _position.value = reduceMotion ? limit : limit + pull;
                    _target = _position.value;
                    _stretch.value = reduceMotion
                        ? 0
                        : (event.delta.dx.abs() / pitch).clamp(0.0, 0.24);
                    final index = tabAt(limit);
                    if (_pressedIndex != index) {
                      _pressedIndex = index;
                      HapticFeedback.selectionClick();
                    }
                  },
                  onPointerUp: (event) {
                    if (_pointer != event.pointer) return;
                    final speed =
                        _velocity?.getVelocity().pixelsPerSecond.dx ?? 0;
                    final lead = _dragging && !reduceMotion
                        ? (0.075 * speed * direction / pitch).clamp(-0.75, 0.75)
                        : 0.0;
                    final index = _dragging
                        ? tabAt(_position.value + lead)
                        : _pressedIndex;
                    _release(commit: true, index: index);
                  },
                  onPointerCancel: (event) {
                    if (_pointer == event.pointer) {
                      _release(commit: false, index: widget.selectedIndex);
                    }
                  },
                  child: AnimatedBuilder(
                    animation: _motion,
                    builder: (context, _) {
                      final lift = _lift.value.clamp(0.0, 1.0);
                      final position = _position.value;
                      final safePosition = position.clamp(
                        0.0,
                        _lastIndex.toDouble(),
                      );
                      final pull =
                          (position - safePosition) * pitch * direction;
                      final bar = Rect.fromCenter(
                        center: Offset(width / 2 + pull / 2, height / 2),
                        width: width + 12 * lift + pull.abs(),
                        height: height + 7 * lift,
                      );
                      final lensStart = itemInset + pitch * (position + 0.5);
                      final jelly = _stretch.value.clamp(0.0, 0.24) * lift;
                      final lens = Rect.fromCenter(
                        center: Offset(
                          rtl ? width - lensStart : lensStart,
                          height / 2 - 2 * lift,
                        ),
                        width: restingLensWidth + 15 * lift + 52 * jelly,
                        height: height - 8 + 15 * lift - 45 * jelly,
                      );

                      final surface = media.highContrast
                          ? palette.panel
                          : (dark
                                    ? const Color(0xFF1F2227)
                                    : const Color(0xFFFFFDF9))
                                .withValues(alpha: dark ? 0.40 : 0.30);
                      final selection = media.highContrast
                          ? palette.active
                          : (dark ? Colors.white : Colors.black).withValues(
                              alpha: (dark ? 0.12 : 0.08) * (1 - lift),
                            );
                      final tabFilter = media.highContrast
                          ? null
                          : _tabFilter(Size(width, height), lens, lift);

                      return Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          CustomPaint(painter: _GlassShadow(bar)),
                          ClipPath(
                            clipper: _GlassClip(bar, lift > 0.01 ? lens : null),
                            child: BackdropFilter(
                              enabled: !media.highContrast,
                              filter: _glassFilter(
                                media,
                                bar.shift(origin),
                                lens.shift(origin),
                                lift,
                                dark,
                              ),
                              child: CustomPaint(
                                painter: _GlassSurface(
                                  bar: bar,
                                  lens: lens,
                                  tint: surface,
                                  selection: selection,
                                  lift: lift,
                                  dark: dark,
                                ),
                              ),
                            ),
                          ),
                          ImageFiltered(
                            enabled: tabFilter != null,
                            imageFilter: tabFilter ?? _identity,
                            child: CustomPaint(
                              painter: tabFilter == null
                                  ? null
                                  : const _TabLayerBounds(),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: itemInset,
                                ),
                                child: Semantics(
                                  container: true,
                                  explicitChildNodes: true,
                                  role: ui.SemanticsRole.tabBar,
                                  child: Row(
                                    children: [
                                      for (final (index, destination)
                                          in widget.destinations.indexed)
                                        Expanded(
                                          child: _buildTab(
                                            context,
                                            index,
                                            destination,
                                            emphasis:
                                                (1 - (position - index).abs())
                                                    .clamp(0.0, 1.0),
                                            lift: tabFilter == null ? lift : 0,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(
    BuildContext context,
    int index,
    ({IconData icon, String label}) destination, {
    required double emphasis,
    required double lift,
  }) {
    final palette = EizhuPalette.of(context);
    final color = Color.lerp(palette.fg3, palette.accentHi, emphasis)!;
    void select() => _select(index);

    return FocusableActionDetector(
      includeFocusSemantics: false,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (focused) {
        if (focused || _focusedIndex == index) {
          setState(() => _focusedIndex = focused ? index : null);
        }
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            select();
            return null;
          },
        ),
      },
      child: Semantics(
        container: true,
        role: ui.SemanticsRole.tab,
        selected: widget.selectedIndex == index,
        label: destination.label,
        excludeSemantics: true,
        onTap: select,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: _capsule,
            color: _focusedIndex == index
                ? palette.hover.withValues(alpha: 0.5)
                : null,
          ),
          child: Transform.scale(
            scale: 1 + 0.14 * lift * emphasis,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(destination.icon, size: 28, color: color),
                const SizedBox(height: 2),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: _labelSize,
                    height: 1.45,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabLayerBounds extends CustomPainter {
  const _TabLayerBounds();

  @override
  void paint(Canvas canvas, Size size) {
    // Include the transparent gaps in the filter input so its origin stays
    // fixed as the lens moves across the row.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.src
        ..color = Colors.transparent,
    );
  }

  @override
  bool shouldRepaint(_TabLayerBounds oldDelegate) => false;
}

class _GlassClip extends CustomClipper<Path> {
  const _GlassClip(this.bar, this.lens);

  final Rect bar;
  final Rect? lens;

  @override
  Path getClip(Size size) {
    final lens = this.lens;
    return _capsule.getOuterPath(bar)..addPath(
      lens == null ? Path() : _capsule.getOuterPath(lens),
      Offset.zero,
    );
  }

  @override
  bool shouldReclip(_GlassClip oldClipper) =>
      bar != oldClipper.bar || lens != oldClipper.lens;
}

class _GlassShadow extends CustomPainter {
  const _GlassShadow(this.bar);

  final Rect bar;

  @override
  void paint(Canvas canvas, Size size) {
    // Keep the shadow out of the backdrop sampled through the glass itself.
    canvas.drawShadow(
      _capsule.getOuterPath(bar),
      const Color(0x40000000),
      9,
      false,
    );
  }

  @override
  bool shouldRepaint(_GlassShadow oldDelegate) => bar != oldDelegate.bar;
}

class _GlassSurface extends CustomPainter {
  const _GlassSurface({
    required this.bar,
    required this.lens,
    required this.tint,
    required this.selection,
    required this.lift,
    required this.dark,
  });

  final Rect bar;
  final Rect lens;
  final Color tint;
  final Color selection;
  final double lift;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final pane = _capsule.getOuterPath(bar);
    canvas.drawPath(pane, Paint()..color = tint);
    // Match the dock clip at the rounded ends and put the 1.2 dp rim inside it.
    final rim = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(pane, Offset.zero)
      ..addPath(_capsule.getOuterPath(bar.deflate(1.2)), Offset.zero);
    canvas.drawPath(
      rim,
      Paint()
        ..shader = _rimGradient(bar, dark ? 0.26 : 0.77, dark ? 0.11 : 0.32),
    );
    final lensPath = _capsule.getOuterPath(lens);
    canvas.drawPath(lensPath, Paint()..color = selection);
    if (lift > 0.01) {
      canvas.drawPath(
        lensPath,
        Paint()
          ..color = Colors.white.withValues(alpha: (dark ? 0.10 : 0.21) * lift),
      );
      canvas.drawPath(
        lensPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..shader = _rimGradient(lens, 0.85 * lift, 0.44 * lift),
      );
    }
  }

  ui.Shader _rimGradient(Rect bounds, double light, double shade) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withValues(alpha: light),
        Colors.white.withValues(alpha: light * 0.16),
        Colors.black.withValues(alpha: shade * 0.30),
        Colors.white.withValues(alpha: light * 0.72),
      ],
      stops: const [0, 0.30, 0.65, 1],
    ).createShader(bounds);
  }

  @override
  bool shouldRepaint(_GlassSurface oldDelegate) =>
      bar != oldDelegate.bar ||
      lens != oldDelegate.lens ||
      tint != oldDelegate.tint ||
      selection != oldDelegate.selection ||
      lift != oldDelegate.lift ||
      dark != oldDelegate.dark;
}
