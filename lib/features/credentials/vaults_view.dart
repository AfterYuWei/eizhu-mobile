import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../terminal/ssh_session.dart';
import 'private_key_field.dart';

/// 凭据标签页。
class VaultsView extends ConsumerWidget {
  const VaultsView({super.key, this.bottomInset = 0});

  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaults =
        ref.watch(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    return Scaffold(
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: FloatingActionButton.extended(
          heroTag: 'fab-vaults', // 唯一 tag，避免 KeepAlive 页面间 Hero 冲突
          onPressed: () => _edit(context, emptyVault),
          label: const Text('新凭据'),
          icon: const Icon(LucideIcons.plus),
        ),
      ),
      body: vaults.isEmpty
          ? EzEmptyState(
              icon: LucideIcons.keyRound,
              title: '暂无凭据',
              message: '集中保存密码与私钥，服务器引用后自动认证',
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                EizhuTokens.spaceMd,
                4,
                EizhuTokens.spaceMd,
                88 + bottomInset,
              ),
              itemCount: vaults.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EizhuTokens.spaceXs),
              itemBuilder: (context, index) {
                final v = vaults[index];
                final bool isKey = v.type == VaultType.privateKey;
                return EzPanel(
                  padding: EdgeInsets.zero,
                  child: EzListRow(
                    // 图标随类型区分（私钥=keyRound 与凭据 tab/空态一致），统一样式默认灰。
                    icon: isKey ? LucideIcons.keyRound : LucideIcons.lock,
                    title: v.name,
                    subtitle: isKey ? '私钥${v.remark.isEmpty ? '' : ' · ${v.remark}'}' : '密码',
                    onTap: () => _edit(context, v),
                    borderRadius: const BorderRadius.all(
                        Radius.circular(EizhuTokens.radiusLg)),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _edit(BuildContext context, VaultEntity vault) async {
    await ezShowSheet(
      context: context,
      title: vault.id.isEmpty ? '新凭据' : '编辑凭据',
      titleAction: vault.id.isEmpty
          ? null
          : _VaultSheetDelete(vault: vault),
      builder: (_) => _VaultEditSheet(vault: vault),
    );
  }
}

class _VaultSheetDelete extends ConsumerWidget {
  final VaultEntity vault;

  const _VaultSheetDelete({required this.vault});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: Icon(LucideIcons.trash2, size: 17, color: EizhuExt.of(context).red),
      onPressed: () async {
        final confirmed = await ezConfirmDialog(
          context,
          title: '删除凭据',
          message: '删除后引用此凭据的服务器将无法认证。',
          confirmLabel: '删除',
          danger: true,
        );
        if (confirmed && context.mounted) {
          await ItemMutations.deleteVault(ref, vault);
          if (context.mounted) Navigator.of(context).pop();
        }
      },
    );
  }
}

class _VaultEditSheet extends ConsumerStatefulWidget {
  final VaultEntity vault;

  const _VaultEditSheet({required this.vault});

  @override
  ConsumerState<_VaultEditSheet> createState() => _VaultEditSheetState();
}

class _VaultEditSheetState extends ConsumerState<_VaultEditSheet> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _privateKey;
  late final TextEditingController _passphrase;
  late final TextEditingController _remark;
  late VaultType _type;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.vault.name);
    _username = TextEditingController(text: widget.vault.username);
    _remark = TextEditingController(text: widget.vault.remark);
    _type = widget.vault.type;
    _password = TextEditingController(text: widget.vault.credential?.password);
    _privateKey = TextEditingController(
      text: widget.vault.credential?.privateKey,
    );
    _passphrase = TextEditingController(
      text: widget.vault.credential?.passphrase,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _privateKey.dispose();
    _passphrase.dispose();
    _remark.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty ||
        (_type == VaultType.password
            ? _password.text.isEmpty
            : _privateKey.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('名称和凭据内容不能为空')));
      return;
    }
    setState(() => _busy = true);
    try {
      if (_type == VaultType.privateKey) {
        parseSshPrivateKey(_privateKey.text, _passphrase.text);
      }
      final credential = switch (_type) {
        VaultType.password => Credential(password: _password.text),
        VaultType.privateKey => Credential(
          privateKey: _privateKey.text,
          passphrase: _passphrase.text.isEmpty ? null : _passphrase.text,
        ),
      };
      await ItemMutations.saveVault(
        ref,
        widget.vault,
        name: name,
        type: _type,
        username: _username.text.trim(),
        remark: _remark.text.trim(),
        credential: credential,
      );
      if (mounted) Navigator.of(context).pop();
    } on SshConnectException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isKey = _type == VaultType.privateKey;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EzTextField(controller: _name, label: '名称', enabled: !_busy),
            const SizedBox(height: EizhuTokens.spaceSm),
            DropdownButtonFormField<VaultType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: '类型'),
              items: const [
                DropdownMenuItem(value: VaultType.password, child: Text('密码')),
                DropdownMenuItem(value: VaultType.privateKey, child: Text('私钥')),
              ],
              onChanged: _busy ? null : (v) => setState(() => _type = v ?? VaultType.password),
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            if (isKey) ...[
              PrivateKeyField(controller: _privateKey, enabled: !_busy),
              const SizedBox(height: EizhuTokens.spaceSm),
              EzTextField(
                controller: _passphrase,
                label: '私钥口令（可选）',
                obscure: true,
                obscureToggle: true,
                enabled: !_busy,
              ),
            ] else
              EzTextField(
                controller: _password,
                label: '密码',
                obscure: true,
                obscureToggle: true,
                enabled: !_busy,
              ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _username,
              label: '默认用户名',
              mono: true,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(controller: _remark, label: '备注', enabled: !_busy),
            const SizedBox(height: EizhuTokens.spaceMd),
            EzBusyButton(label: '保存', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
