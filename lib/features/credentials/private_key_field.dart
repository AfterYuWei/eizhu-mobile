import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';

class PrivateKeyField extends StatefulWidget {
  const PrivateKeyField({
    super.key,
    required this.controller,
    required this.enabled,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  State<PrivateKeyField> createState() => _PrivateKeyFieldState();
}

class _PrivateKeyFieldState extends State<PrivateKeyField> {
  late bool _visible = widget.controller.text.isEmpty;

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: widget.enabled
              ? () => setState(() => _visible = true)
              : null,
          icon: const Icon(LucideIcons.eye),
          label: const Text('显示已保存的私钥'),
        ),
      );
    }
    return EzTextField(
      controller: widget.controller,
      label: '私钥（OpenSSH 格式）',
      sensitive: true,
      keyboardType: TextInputType.multiline,
      maxLines: 4,
      minLines: 3,
      mono: true,
      enabled: widget.enabled,
      suffix: IconButton(
        tooltip: '隐藏私钥',
        onPressed: widget.enabled
            ? () => setState(() => _visible = false)
            : null,
        icon: const Icon(LucideIcons.eyeOff),
      ),
    );
  }
}
