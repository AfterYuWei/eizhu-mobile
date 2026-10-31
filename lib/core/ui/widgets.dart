import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';
import 'theme.dart';

export 'theme.dart';
export 'tokens.dart';

/// 共享 UI 组件库：收敛各页面重复的按钮 / 输入框 / 列表行 / 弹层模式，
/// 视觉对齐桌面端（墨色主按钮、发丝边面板、大写 eyebrow、等宽副标题）。

/// 发丝边分组面板（对应桌面 settings-card / pf-group：edge-soft 边框 + 12px 圆角）。
class EzPanel extends StatelessWidget {
  const EzPanel({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.radius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  /// 覆盖卡片圆角（默认 radiusLg；主页大卡片用 radiusXl）。
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final ext = EizhuExt.of(context);
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(EizhuTokens.spaceMd),
      decoration: BoxDecoration(
        color: color ?? EizhuPalette.of(context).panel,
        borderRadius: BorderRadius.circular(radius ?? EizhuTokens.radiusLg),
        border: Border.all(color: ext.edgeSoft),
      ),
      child: child,
    );
  }
}

/// 大写 eyebrow 小节标题（桌面 .sdetail-label / .vault-sheet-eyebrow）。
class EzSectionHeader extends StatelessWidget {
  const EzSectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: EizhuTokens.spaceXs),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: p.fg4,
        ),
      ),
    );
  }
}

/// 表单字段上方的小标签（桌面 vault-sheet meta 标签样式）。
class EzFieldLabel extends StatelessWidget {
  const EzFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
          color: p.fg4,
        ),
      ),
    );
  }
}

/// 统一输入框：灰填充 + 6px 圆角 + 聚焦泛蓝；[mono] 用于主机/端口/命令。
class EzTextField extends StatelessWidget {
  const EzTextField({
    super.key,
    this.controller,
    this.hint,
    this.label,
    this.prefixIcon,
    this.suffix,
    this.obscure = false,
    this.obscureToggle = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.mono = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
    this.autofillHints,
  });

  final TextEditingController? controller;
  final String? hint;
  final String? label;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool obscure;
  final bool obscureToggle;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool mono;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final TextAlign textAlign;
  final bool autofocus;
  final List<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    Widget field = TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      enabled: enabled,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: maxLength,
      textAlign: textAlign,
      autofocus: autofocus,
      autofillHints: autofillHints,
      style: mono
          ? EizhuTheme.mono(
              context,
              size: 13.5,
              color: EizhuPalette.of(context).fg,
            )
          : Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, size: EizhuTokens.iconSize - 1),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 40,
        ),
        suffixIcon: _buildSuffix(),
        isDense: true,
        counterText: '',
      ),
    );
    if (label != null) {
      field = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [EzFieldLabel(label!), field],
      );
    }
    return field;
  }

  Widget? _buildSuffix() {
    if (obscureToggle) {
      return _ObscureToggle();
    }
    return suffix;
  }
}

class _ObscureToggle extends StatefulWidget {
  @override
  State<_ObscureToggle> createState() => _ObscureToggleState();
}

class _ObscureToggleState extends State<_ObscureToggle> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => setState(() => _hidden = !_hidden),
      icon: Icon(_hidden ? LucideIcons.eyeOff : LucideIcons.eye, size: 16),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// 列表行：36px 圆角图标块（accentBg/accent）+ 标题 + 等宽副标题 + 尾部。
class EzListRow extends StatelessWidget {
  const EzListRow({
    super.key,
    this.icon,
    this.iconColor,
    this.iconBg,
    this.leading,
    required this.title,
    this.subtitle,
    this.subtitleMono = false,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.large = false,
  });

  final IconData? icon;
  final Color? iconColor;
  final Color? iconBg;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final bool subtitleMono;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// 行放进圆角卡片（EzPanel padding: zero）时传入卡片圆角，水波纹随之裁剪。
  final BorderRadius? borderRadius;

  /// 大卡模式（主页服务器卡）：更大的标题与行高，配 44px 自定义 leading。
  final bool large;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: borderRadius,
      child: Container(
        constraints: BoxConstraints(
          minHeight: large ? 72 : EizhuTokens.rowHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: EizhuTokens.spaceMd),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: EizhuTokens.spaceSm),
            ] else if (icon != null) ...[
              Container(
                width: EizhuTokens.iconBox,
                height: EizhuTokens.iconBox,
                decoration: BoxDecoration(
                  color: iconBg ?? p.active,
                  borderRadius: BorderRadius.circular(EizhuTokens.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: EizhuTokens.iconSize,
                  color: iconColor ?? p.fg3,
                ),
              ),
              const SizedBox(width: EizhuTokens.spaceSm),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: large ? 16 : 15,
                      fontWeight: large ? FontWeight.w600 : FontWeight.w500,
                      color: p.fg,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleMono
                          ? EizhuTheme.mono(
                              context,
                              size: large ? 12.5 : 12,
                              color: p.fg4,
                            )
                          : TextStyle(
                              fontSize: large ? 13.5 : 13,
                              color: p.fg4,
                            ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: EizhuTokens.spaceXs),
              trailing!,
            ],
            if (showChevron) ...[
              const SizedBox(width: EizhuTokens.spaceXxs),
              Icon(LucideIcons.chevronRight, size: 16, color: p.fg5),
            ],
          ],
        ),
      ),
    );
  }
}

/// 语义状态药丸：文字纯色 + 12% 同色底 + 30% 同色边框（桌面 .sync-status-pill 公式）。
class EzStatusPill extends StatelessWidget {
  const EzStatusPill(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// 6px 状态圆点（桌面 .shell-connection-dot）。
class EzStatusDot extends StatelessWidget {
  const EzStatusDot(this.color, {super.key, this.size = EizhuTokens.statusDot});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// 空状态：淡图标 + 标题 + 描述（桌面 vault 空态配方）。
class EzEmptyState extends StatelessWidget {
  const EzEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: EizhuTokens.spaceLg,
          vertical: EizhuTokens.spaceXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: p.fg5),
            const SizedBox(height: EizhuTokens.spaceSm),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: p.fg2,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.6, color: p.fg4),
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: EizhuTokens.spaceMd),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 主按钮（墨色实心）+ busy 内嵌 spinner；[danger] 为红色危险操作。
class EzBusyButton extends StatelessWidget {
  const EzBusyButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.danger = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool danger;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Color? bg = danger ? cs.error : null;
    final Color? fg = danger ? cs.onError : null;
    Widget child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: fg ?? cs.onPrimary,
            ),
          ),
          const SizedBox(width: EizhuTokens.spaceXs),
        ],
        Text(label),
      ],
    );
    if (expand) child = SizedBox(width: double.infinity, child: child);
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: (bg == null && fg == null)
          ? null
          : FilledButton.styleFrom(backgroundColor: bg, foregroundColor: fg),
      child: child,
    );
  }
}

/// 统一确认对话框；返回 true 表示确认。
Future<bool> ezConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = '确认',
  String cancelLabel = '取消',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: danger
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// 底部弹层骨架：拖动条 + 标题行（可带删除等动作）+ 内容 + 键盘避让。
Future<T?> ezShowSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  Widget? titleAction,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    builder: (context) {
      final p = EizhuPalette.of(context);
      final double keyboard = MediaQuery.of(context).viewInsets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  EizhuTokens.spaceLg,
                  4,
                  EizhuTokens.spaceLg,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: p.fg,
                        ),
                      ),
                    ),
                    ?titleAction,
                  ],
                ),
              ),
              Flexible(child: builder(context)),
            ],
          ),
        ),
      );
    },
  );
}

/// 内联错误提示条（桌面 .account-error：redBg 底 + redDeep 文字 + 6px 圆角）。
class EzErrorBar extends StatelessWidget {
  const EzErrorBar(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ext = EizhuExt.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: ext.redBg,
        borderRadius: BorderRadius.circular(EizhuTokens.radiusSm),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12.5, height: 1.45, color: ext.redDeep),
      ),
    );
  }
}

/// 分组筛选药丸：选中墨底白字，未选中白底发丝边（桌面 category-pill）。
class EzFilterPill extends StatelessWidget {
  const EzFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return InkWell(
      onTap: onSelected,
      borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.fg : p.panel,
          borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
          border: Border.all(color: selected ? p.fg : p.edgePanelStrong),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: selected ? p.panel : p.fg3,
          ),
        ),
      ),
    );
  }
}

/// 搜索输入（28→36 高、药丸造型，对齐桌面顶栏搜索）。
class EzSearchField extends StatelessWidget {
  const EzSearchField({super.key, required this.hint, this.onChanged});

  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return TextField(
      onChanged: onChanged,
      style: TextStyle(fontSize: 14, color: p.fg),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(LucideIcons.search, size: 16),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 40,
        ),
        isDense: true,
        filled: true,
        fillColor: p.panel,
        contentPadding: EdgeInsets.zero,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
          borderSide: BorderSide(color: p.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
          borderSide: BorderSide(color: p.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
          borderSide: BorderSide(color: p.border, width: 1.2),
        ),
      ),
    );
  }
}

/// 底部导航项定义。
class EzNavItem {
  const EzNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// 悬浮胶囊底部导航（1:1 复刻 Telegram）：
/// 白色胶囊 dock 悬浮于内容之上，图标+文字常显；
/// 选中项为撑满 dock 高度的浅蓝药丸（切换时在槽位间滑动）。
class EzNavBar extends StatelessWidget {
  const EzNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<EzNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// dock 总高（TG 实测 56.4dp，药丸上下各留 ~4.5dp）。
  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final double inset = MediaQuery.paddingOf(context).bottom;
    final int n = items.length;
    return Container(
      margin: EdgeInsets.fromLTRB(
        EizhuTokens.spaceXl,
        0,
        EizhuTokens.spaceXl,
        EizhuTokens.spaceSm + inset,
      ),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (var i = 0; i < n; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  // TG 同款缩放选中：新选中项药丸从小放大，
                  // 失去选中项从大缩小（上下留边距，不贴 dock 边缘）。
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedScale(
                        scale: i == currentIndex ? 1 : 0,
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: EizhuTokens.spaceXs - 2,
                            vertical: EizhuTokens.spaceXxs,
                          ),
                          decoration: BoxDecoration(
                            color: p.active,
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusPill,
                            ),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            items[i].icon,
                            size: 18,
                            color: i == currentIndex ? p.fg : p.fg3,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.1,
                              color: i == currentIndex ? p.fg : p.fg3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// FAB 定位：落在悬浮胶囊 dock（EzNavBar）上方一档。
/// 列表页是嵌套 Scaffold，感知不到外层 dock 高度，需要显式让位。
class EzDockFabLocation extends FloatingActionButtonLocation {
  const EzDockFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final double inset = geometry.minViewPadding.bottom;
    final double fabH = geometry.floatingActionButtonSize.height;
    final double x =
        geometry.scaffoldSize.width -
        geometry.floatingActionButtonSize.width -
        kFloatingActionButtonMargin;
    final double y =
        geometry.scaffoldSize.height -
        inset -
        EzNavBar.height -
        EizhuTokens.spaceSm /*dock 下边距*/ -
        EizhuTokens.spaceLg /*与 dock 的间距*/ -
        fabH;
    return Offset(x, y);
  }
}
