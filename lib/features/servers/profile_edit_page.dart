import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../credentials/private_key_field.dart';
import '../terminal/ssh_session.dart';

/// 服务器编辑页（新建/编辑复用）。写路径统一经 ItemMutations → outbox。
///
/// 表单按「连接 / 认证 / 其他」分组进发丝边面板，对齐桌面 ProfileForm。
class ProfileEditPage extends ConsumerStatefulWidget {
  final ProfileEntity profile;
  final List<GroupEntity> groups;

  /// 新建时预设的分组（分组详情页 FAB 用）。
  final String? initialGroupId;

  const ProfileEditPage({
    super.key,
    required this.profile,
    required this.groups,
    this.initialGroupId,
  });

  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  late final TextEditingController _name;
  late final TextEditingController _host;
  late final TextEditingController _port;
  late final TextEditingController _username;
  late final TextEditingController _note;
  late AuthType _authType;
  String? _vaultId;
  String? _groupId;
  final _password = TextEditingController();
  final _privateKey = TextEditingController();
  final _passphrase = TextEditingController();
  bool _busy = false;
  bool get _isNew => widget.profile.id.isEmpty;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _name = TextEditingController(text: p.name);
    _host = TextEditingController(text: p.host);
    _port = TextEditingController(text: '${p.port}');
    _username = TextEditingController(text: p.username);
    _note = TextEditingController(text: p.note);
    _authType = p.authType;
    _vaultId = p.vaultId;
    _groupId = p.groupId ?? widget.initialGroupId;
    _password.text = p.inlineCredential?.password ?? '';
    _privateKey.text = p.inlineCredential?.privateKey ?? '';
    _passphrase.text = p.inlineCredential?.passphrase ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _host.dispose();
    _port.dispose();
    _username.dispose();
    _note.dispose();
    _password.dispose();
    _privateKey.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim();
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    if (name.isEmpty || host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('名称和主机不能为空')));
      return;
    }
    if (port == null || port < 1 || port > 65535) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入 1–65535 之间的端口')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (_authType == AuthType.key) {
        parseSshPrivateKey(_privateKey.text, _passphrase.text);
      }
      final inline = switch (_authType) {
        AuthType.password => Credential(password: _password.text),
        AuthType.key => Credential(privateKey: _privateKey.text, passphrase: _passphrase.text),
        _ => null,
      };
      await ItemMutations.saveProfile(
        ref,
        widget.profile,
        name: name,
        host: host,
        port: port,
        username: _username.text.trim(),
        authType: _authType,
        vaultId: _vaultId,
        inlineCredential: inline,
        groupId: _groupId,
        tags: widget.profile.tags,
        note: _note.text,
        options: widget.profile.options,
      );
      if (mounted) Navigator.of(context).pop();
    } on SshConnectException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await ezConfirmDialog(
      context,
      title: '删除服务器',
      message: '确定删除「${widget.profile.name}」？',
      confirmLabel: '删除',
      danger: true,
    );
    if (confirmed && mounted) {
      await ItemMutations.deleteProfile(ref, widget.profile);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vaults =
        ref.watch(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? '新服务器' : '编辑服务器'),
        actions: [
          if (!_isNew)
            IconButton(
              icon: const Icon(LucideIcons.trash2, size: 18),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(EizhuTokens.spaceMd),
        children: [
          const EzSectionHeader('连接'),
          EzPanel(
            child: Column(
              children: [
                EzTextField(controller: _name, label: '名称', enabled: !_busy),
                const SizedBox(height: EizhuTokens.spaceSm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: EzTextField(
                        controller: _host,
                        label: '主机',
                        mono: true,
                        enabled: !_busy,
                      ),
                    ),
                    const SizedBox(width: EizhuTokens.spaceSm),
                    Expanded(
                      child: EzTextField(
                        controller: _port,
                        label: '端口',
                        mono: true,
                        keyboardType: TextInputType.number,
                        enabled: !_busy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: EizhuTokens.spaceSm),
                EzTextField(controller: _username, label: '用户名', mono: true, enabled: !_busy),
              ],
            ),
          ),
          const SizedBox(height: EizhuTokens.spaceMd),
          const EzSectionHeader('认证'),
          EzPanel(
            child: Column(
              children: [
                _Dropdown<AuthType>(
                  label: '认证方式',
                  value: _authType,
                  items: const [
                    DropdownMenuItem(value: AuthType.password, child: Text('密码')),
                    DropdownMenuItem(value: AuthType.key, child: Text('私钥')),
                    DropdownMenuItem(value: AuthType.vault, child: Text('凭据库')),
                    DropdownMenuItem(value: AuthType.agent, child: Text('Agent（暂不支持）')),
                    DropdownMenuItem(value: AuthType.none, child: Text('无')),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _authType = v ?? AuthType.password),
                ),
                if (_authType == AuthType.password) ...[
                  const SizedBox(height: EizhuTokens.spaceSm),
                  EzTextField(
                    controller: _password,
                    label: '密码',
                    obscure: true,
                    obscureToggle: true,
                    enabled: !_busy,
                  ),
                ],
                if (_authType == AuthType.key) ...[
                  const SizedBox(height: EizhuTokens.spaceSm),
                  PrivateKeyField(
                    controller: _privateKey,
                    enabled: !_busy,
                  ),
                  const SizedBox(height: EizhuTokens.spaceSm),
                  EzTextField(
                    controller: _passphrase,
                    label: '私钥口令（可选）',
                    obscure: true,
                    obscureToggle: true,
                    enabled: !_busy,
                  ),
                ],
                if (_authType == AuthType.vault) ...[
                  const SizedBox(height: EizhuTokens.spaceSm),
                  _Dropdown<String>(
                    label: '选择凭据',
                    value: vaults.any((vault) => vault.id == _vaultId) ? _vaultId : null,
                    items: [
                      for (final v in vaults)
                        DropdownMenuItem(
                            value: v.id,
                            child: Text('${v.name}（${v.username.isEmpty ? v.type.wire : v.username}）')),
                    ],
                    onChanged: _busy ? null : (v) => setState(() => _vaultId = v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: EizhuTokens.spaceMd),
          const EzSectionHeader('其他'),
          EzPanel(
            child: Column(
              children: [
                _Dropdown<String?>(
                  label: '分组',
                  value: _groupId,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('不分组')),
                    for (final g in widget.groups) DropdownMenuItem(value: g.id, child: Text(g.name)),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _groupId = v),
                ),
                const SizedBox(height: EizhuTokens.spaceSm),
                EzTextField(controller: _note, label: '备注', maxLines: 2, minLines: 2, enabled: !_busy),
              ],
            ),
          ),
          const SizedBox(height: EizhuTokens.spaceLg),
          EzBusyButton(label: '保存', busy: _busy, onPressed: _save),
          const SizedBox(height: EizhuTokens.spaceLg),
        ],
        ),
      ),
    );
  }
}

/// 上标签 + 下拉选择（与 EzTextField 的上方标签风格一致）。
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EzFieldLabel(label),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          isDense: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              size: 20, color: EizhuPalette.of(context).fg4),
          decoration: const InputDecoration(),
        ),
      ],
    );
  }
}
