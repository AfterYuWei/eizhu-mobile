import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';
import 'theme.dart';

export 'theme.dart';
export 'tokens.dart';

/// 手机与平板共用的按钮、输入框、列表与弹层。

/// 以底色和圆角区分内容组。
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
    return Material(
      color: color ?? EizhuPalette.of(context).panel,
      borderRadius: BorderRadius.circular(radius ?? EizhuTokens.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(EizhuTokens.spaceMd),
          child: child,
        ),
      ),
    );
  }
}

/// 列表分组标题。
class EzSectionHeader extends StatelessWidget {
  const EzSectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: EizhuTokens.spaceXs),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: p.fg3,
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
    this.sensitive = false,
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
  final bool sensitive;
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
  Widget build(BuildContext context) => obscureToggle
      ? _ObscureToggle(field: this)
      : _buildField(context, hidden: obscure);

  Widget _buildField(
    BuildContext context, {
    required bool hidden,
    Widget? toggle,
  }) {
    Widget field = TextFormField(
      controller: controller,
      obscureText: hidden,
      autocorrect: !sensitive && !obscure,
      enableSuggestions: !sensitive && !obscure,
      enableIMEPersonalizedLearning: !sensitive && !obscure,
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
        suffixIcon: toggle ?? suffix,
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
}

class _ObscureToggle extends StatefulWidget {
  const _ObscureToggle({required this.field});

  final EzTextField field;

  @override
  State<_ObscureToggle> createState() => _ObscureToggleState();
}

class _ObscureToggleState extends State<_ObscureToggle> {
  late bool _hidden = widget.field.obscure;

  @override
  Widget build(BuildContext context) {
    return widget.field._buildField(
      context,
      hidden: _hidden,
      toggle: IconButton(
        tooltip: _hidden ? '显示密码' : '隐藏密码',
        onPressed: widget.field.enabled
            ? () => setState(() => _hidden = !_hidden)
            : null,
        icon: Icon(_hidden ? LucideIcons.eyeOff : LucideIcons.eye, size: 16),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// 列表行：36px 圆角图标块（accentBg/accent）+ 标题 + 等宽副标题 + 尾部。
class EzListRow extends StatelessWidget {
  const EzListRow({
    super.key,
    this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    this.titleColor,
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
  final Widget? leading;
  final String title;

  /// 标题颜色（默认前景色；危险行可传语义红）。
  final Color? titleColor;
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
              SizedBox(
                width: EizhuTokens.iconBox,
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
                      color: titleColor ?? p.fg,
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

/// 只用浅底和文字标示状态。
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

/// 空状态说明，可放置直接操作入口。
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: EizhuTokens.spaceLg,
          vertical: EizhuTokens.spaceXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: p.elevated,
                borderRadius: BorderRadius.circular(EizhuTokens.radiusXl),
              ),
              child: Icon(icon, size: 24, color: p.fg3),
            ),
            const SizedBox(height: EizhuTokens.spaceMd),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: p.fg,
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
