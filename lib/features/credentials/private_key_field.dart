import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/storage/file_bridge.dart';
import '../../core/ui/widgets.dart';
import 'ssh_key_generator.dart';

/// OpenSSH 私钥编辑控件：支持默认隐藏已保存私钥、从系统文件导入密钥文件、
/// 以及本地一键生成 Ed25519 密钥对并复制公钥。
class PrivateKeyField extends StatefulWidget {
  const PrivateKeyField({
    super.key,
    required this.controller,
    required this.enabled,
    this.onGenerated,
    this.initialPublicKey,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<GeneratedSshKeyPair>? onGenerated;
  final String? initialPublicKey;

  @override
  State<PrivateKeyField> createState() => _PrivateKeyFieldState();
}

class _PrivateKeyFieldState extends State<PrivateKeyField> {
  late bool _visible = widget.controller.text.isEmpty;
  bool _working = false;
  late String? _publicKey = widget.initialPublicKey;

  Future<void> _importFromFile() async {
    if (!widget.enabled || _working) return;
    setState(() => _working = true);
    PickedNativeFile? picked;
    try {
      picked = await NativeFileBridge.pickFile();
      if (picked == null || !mounted) return;
      final size = await picked.file.length();
      if (size > 256 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('文件过大，请选择有效的 OpenSSH 私钥文件')),
          );
        }
        return;
      }
      final content = await picked.file.readAsString();
      if (!mounted) return;
      widget.controller.text = content.trim();
      setState(() => _visible = true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导入密钥文件 ${picked.name}')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法读取所选密钥文件')));
      }
    } finally {
      await picked?.cleanup();
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _generateKey() async {
    if (!widget.enabled || _working) return;
    setState(() => _working = true);
    try {
      final pair = await SshKeyGenerator.generateEd25519();
      if (!mounted) return;
      widget.controller.text = pair.privateKeyPem;
      setState(() {
        _visible = true;
        _publicKey = pair.publicKey;
      });
      widget.onGenerated?.call(pair);
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已生成 Ed25519 密钥对，可复制公钥部署到服务器')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _copyPublicKey() async {
    final key = _publicKey;
    if (key == null || key.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: key));
    HapticFeedback.lightImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已复制公钥（可追加至 ~/.ssh/authorized_keys）')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_visible)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.enabled
                  ? () => setState(() => _visible = true)
                  : null,
              icon: const Icon(LucideIcons.eye, size: 16),
              label: const Text('显示已保存的私钥'),
            ),
          )
        else
          EzTextField(
            controller: widget.controller,
            label: '私钥（OpenSSH 格式）',
            hint: '-----BEGIN OPENSSH PRIVATE KEY-----',
            sensitive: true,
            keyboardType: TextInputType.multiline,
            maxLines: 4,
            minLines: 3,
            mono: true,
            enabled: widget.enabled && !_working,
            suffix: IconButton(
              tooltip: '隐藏私钥',
              onPressed: widget.enabled
                  ? () => setState(() => _visible = false)
                  : null,
              icon: const Icon(LucideIcons.eyeOff, size: 17),
            ),
          ),
        const SizedBox(height: EizhuTokens.spaceXs),
        Wrap(
          spacing: EizhuTokens.spaceXs,
          runSpacing: EizhuTokens.spaceXxs,
          children: [
            ActionChip(
              avatar: const Icon(LucideIcons.fileKey2, size: 15),
              label: const Text('导入文件'),
              onPressed: (widget.enabled && !_working) ? _importFromFile : null,
            ),
            ActionChip(
              avatar: const Icon(LucideIcons.sparkles, size: 15),
              label: const Text('生成 Ed25519'),
              onPressed: (widget.enabled && !_working) ? _generateKey : null,
            ),
            if (_publicKey != null && _publicKey!.isNotEmpty)
              ActionChip(
                avatar: Icon(LucideIcons.copy, size: 15, color: p.accent),
                label: const Text('复制公钥'),
                onPressed: _copyPublicKey,
              ),
          ],
        ),
      ],
    );
  }
}
