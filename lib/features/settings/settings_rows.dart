import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';

/// 设置二级页的字段行（对齐桌面端 settings-field）：左「标题 + 灰描述」、右控件。
/// 无背景、无分割线；传入 onTap 时带水波纹，页面级留白由外层 padding 负责。
class SettingsFieldRow extends StatelessWidget {
  const SettingsFieldRow({
    super.key,
    required this.title,
    this.desc,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final String title;
  final String? desc;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// 危险操作行（如退出登录）：标题用语义红。
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
      child: Container(
        constraints: const BoxConstraints(minHeight: EizhuTokens.rowHeight),
        padding: const EdgeInsets.symmetric(vertical: EizhuTokens.spaceXs),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: danger ? ext.red : p.fg,
                    ),
                  ),
                  if (desc != null && desc!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(desc!, style: TextStyle(fontSize: 12.5, color: p.fg4)),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: EizhuTokens.spaceSm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 字段行右侧「当前值 + chevron」组合（点击进入选择的行）。
class SettingsChevronValue extends StatelessWidget {
  const SettingsChevronValue(this.value, {super.key});

  final String value;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: TextStyle(fontSize: 13, color: p.fg4)),
        const SizedBox(width: EizhuTokens.spaceXxs),
        Icon(LucideIcons.chevronRight, size: 16, color: p.fg5),
      ],
    );
  }
}
