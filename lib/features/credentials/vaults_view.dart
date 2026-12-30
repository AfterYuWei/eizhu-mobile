import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../terminal/ssh_session.dart';
import 'private_key_field.dart';
import 'ssh_key_generator.dart';

/// 打开新建或编辑凭据弹层（供凭据页与服务器编辑页共用）。
Future<void> showVaultEditSheet(BuildContext context, {VaultEntity? vault}) {
  final target = vault ?? emptyVault;
  return ezShowSheet<void>(
    context: context,
    title: target.id.isEmpty ? '新凭据' : '编辑凭据',
    titleAction: target.id.isEmpty ? null : _VaultSheetDelete(vault: target),
    builder: (_) => _VaultEditSheet(vault: target),
  );
}

/// 凭据标签页。
class VaultsView extends ConsumerWidget {
  const VaultsView({super.key, this.bottomInset = 0});

  final double bottomInset;

  static String _subtitleFor(VaultEntity v) {
    final parts = <String>[
      v.type == VaultType.privateKey ? '私钥' : '密码',
      if (v.username.isNotEmpty) v.username,
      if (v.remark.isNotEmpty) v.remark,
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = EizhuPalette.of(context);
    final vaults =
        ref.watch(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    return Scaffold(
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: FloatingActionButton.extended(
          heroTag: 'fab-vaults', // 唯一 tag，避免 KeepAlive 页面间 Hero 冲突
          onPressed: () => showVaultEditSheet(context),
          label: const Text('新凭据'),
          icon: const Icon(LucideIcons.plus),
        ),
      ),
      body: vaults.isEmpty
          ? const EzEmptyState(
              icon: LucideIcons.keyRound,
              title: '暂无凭据',
              message: '集中保存密码与私钥，服务器引用后自动认证',
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                20,
                EizhuTokens.spaceXs,
                20,
                88 + bottomInset,
              ),
              itemCount: vaults.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EizhuTokens.spaceSm),
              itemBuilder: (context, index) {
                final v = vaults[index];
                final bool isKey = v.type == VaultType.privateKey;
                return EzPanel(
                  padding: EdgeInsets.zero,
                  radius: EizhuTokens.radiusXl,
                  child: EzListRow(
                    large: true,
                    leading: SizedBox(
                      width: 44,
                      height: 44,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: pal.elevated,
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusLg,
                          ),
                        ),
                        child: Icon(
                          isKey ? LucideIcons.keyRound : LucideIcons.lock,
                          size: 20,
                          color: pal.fg3,
                        ),
                      ),
                    ),
                    title: v.name,
                    subtitle: _subtitleFor(v),
                    onTap: () => showVaultEditSheet(context, vault: v),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(EizhuTokens.radiusXl),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _VaultSheetDelete extends ConsumerWidget {
  final VaultEntity vault;

  const _VaultSheetDelete({required this.vault});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: '删除凭据',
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
  String? _publicKey;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.vault.name);
    _username = TextEditingController(text: widget.vault.username);
    _remark = TextEditingController(text: widget.vault.remark);
    _type = widget.vault.type;
    _publicKey = widget.vault.credential?.publicKey;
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
          publicKey: (_publicKey == null || _publicKey!.isEmpty)
              ? null
              : _publicKey,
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
            EzTextField(
              controller: _name,
              label: '名称',
              hint: '例如：生产环境密钥',
              textInputAction: TextInputAction.next,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzDropdownField<VaultType>(
              label: '类型',
              value: _type,
              items: const [
                DropdownMenuItem(value: VaultType.password, child: Text('密码')),
                DropdownMenuItem(
                  value: VaultType.privateKey,
                  child: Text('私钥'),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _type = v ?? VaultType.password),
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            if (isKey) ...[
              PrivateKeyField(
                controller: _privateKey,
                enabled: !_busy,
                initialPublicKey: _publicKey,
                onGenerated: (GeneratedSshKeyPair pair) {
                  setState(() => _publicKey = pair.publicKey);
                },
              ),
              const SizedBox(height: EizhuTokens.spaceSm),
              EzTextField(
                controller: _passphrase,
                label: '私钥口令（可选）',
                hint: '私钥设置了保护口令时填写',
                obscure: true,
                obscureToggle: true,
                enabled: !_busy,
              ),
            ] else
              EzTextField(
                controller: _password,
                label: '密码',
                hint: '输入登录密码',
                obscure: true,
                obscureToggle: true,
                enabled: !_busy,
              ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _username,
              label: '默认用户名',
              hint: '例如：root 或 ubuntu（可选）',
              mono: true,
              textInputAction: TextInputAction.next,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzTextField(
              controller: _remark,
              label: '备注',
              hint: '用途说明（可选）',
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceMd),
            EzBusyButton(label: '保存', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
