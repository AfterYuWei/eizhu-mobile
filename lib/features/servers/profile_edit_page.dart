import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../credentials/private_key_field.dart';
import '../credentials/vaults_view.dart';
import '../terminal/ssh_proxy.dart';
import '../terminal/ssh_session.dart';
import 'server_icons.dart';

/// 服务器编辑页（新建/编辑复用）。写路径统一经 ItemMutations → outbox。
///
/// 表单按「连接 / 认证 / 其他」分组进面板，对齐桌面 ProfileForm。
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
  String? _icon;
  final _password = TextEditingController();
  final _privateKey = TextEditingController();
  final _passphrase = TextEditingController();
  late SshProxyType _proxyType;
  String? _jumpProfileId;
  late final TextEditingController _proxyHost;
  late final TextEditingController _proxyPort;
  late final TextEditingController _proxyUser;
  late final TextEditingController _proxyPassword;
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
    _icon = p.icon;
    _password.text = p.inlineCredential?.password ?? '';
    _privateKey.text = p.inlineCredential?.privateKey ?? '';
    _passphrase.text = p.inlineCredential?.passphrase ?? '';
    SshProxyConfig initialProxy;
    try {
      initialProxy = SshProxyConfig.fromOptions(p.options);
    } catch (_) {
      initialProxy = const SshProxyConfig();
    }
    _proxyType = initialProxy.type;
    _jumpProfileId = initialProxy.jumpProfileId;
    _proxyHost = TextEditingController(text: initialProxy.host);
    _proxyPort = TextEditingController(
      text: initialProxy.type == SshProxyType.direct
          ? '1080'
          : '${initialProxy.port}',
    );
    _proxyUser = TextEditingController(text: initialProxy.username);
    _proxyPassword = TextEditingController(text: p.proxyPassword ?? '');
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
    _proxyHost.dispose();
    _proxyPort.dispose();
    _proxyUser.dispose();
    _proxyPassword.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final host = _host.text.trim();
    final name = _name.text.trim().isEmpty ? host : _name.text.trim();
    final port = int.tryParse(_port.text.trim());
    if (host.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请输入主机地址或域名')));
      return;
    }
    if (port == null || port < 1 || port > 65535) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请输入 1–65535 之间的端口')));
      return;
    }
    if (_authType == AuthType.key && _privateKey.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请粘贴私钥内容')));
      return;
    }
    final vaults =
        ref.read(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    if (_authType == AuthType.vault &&
        (_vaultId == null || !vaults.any((v) => v.id == _vaultId))) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请选择一个凭据，或先新建凭据')));
      return;
    }
    final proxyPort = int.tryParse(_proxyPort.text.trim()) ?? 0;
    final proxyConfig = SshProxyConfig(
      type: _proxyType,
      jumpProfileId: _jumpProfileId,
      host: _proxyHost.text.trim(),
      port: proxyPort,
      username: _proxyUser.text.trim(),
    );
    try {
      proxyConfig.validate();
    } on SshConnectException catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    setState(() => _busy = true);
    try {
      if (_authType == AuthType.key) {
        parseSshPrivateKey(_privateKey.text, _passphrase.text);
      }
      final inline = switch (_authType) {
        AuthType.password => Credential(password: _password.text),
        AuthType.key => Credential(
          privateKey: _privateKey.text,
          passphrase: _passphrase.text,
        ),
        _ => null,
      };
      final mergedOptions = proxyConfig.mergeIntoOptions(
        widget.profile.options,
      );
      final proxyPwd =
          (_proxyType == SshProxyType.socks5 || _proxyType == SshProxyType.http)
          ? _proxyPassword.text
          : '';
      await ItemMutations.saveProfile(
        ref,
        widget.profile,
        name: name,
        host: host,
        port: port,
        username: _username.text.trim().isEmpty
            ? 'root'
            : _username.text.trim(),
        authType: _authType,
        vaultId: _vaultId,
        inlineCredential: inline,
        proxyPassword: proxyPwd,
        groupId: _groupId,
        icon: _icon,
        tags: widget.profile.tags,
        note: _note.text,
        options: mergedOptions,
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

  Future<void> _pickIcon() async {
    final p = EizhuPalette.of(context);
    await ezShowSheet<void>(
      context: context,
      title: '选择图标',
      builder: (sheetContext) {
        final current = _icon;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              EizhuTokens.spaceLg,
              EizhuTokens.spaceSm,
              EizhuTokens.spaceLg,
              EizhuTokens.spaceLg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EzPanel(
                  padding: EdgeInsets.zero,
                  color: p.elevated,
                  child: EzListRow(
                    icon: LucideIcons.sparkles,
                    title: '自动识别系统图标',
                    subtitle: '首次连接 SSH 后自动识别 Linux/macOS 发行版',
                    showChevron: false,
                    trailing:
                        (current == null ||
                            current.isEmpty ||
                            current.startsWith(autoServerIconPrefix))
                        ? Icon(LucideIcons.check, size: 18, color: p.accent)
                        : null,
                    onTap: () {
                      setState(() => _icon = '');
                      Navigator.of(sheetContext).pop();
                    },
                    borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
                  ),
                ),
                const SizedBox(height: EizhuTokens.spaceMd),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: selectableServerIcons.length,
                  itemBuilder: (context, index) {
                    final (key, label) = selectableServerIcons[index];
                    final selected = current == key;
                    return Material(
                      color: selected ? p.accentBg : p.elevated,
                      borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          EizhuTokens.radiusLg,
                        ),
                        onTap: () {
                          setState(() => _icon = key);
                          Navigator.of(sheetContext).pop();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusLg,
                            ),
                            border: Border.all(
                              color: selected ? p.accent : Colors.transparent,
                              width: 1.4,
                            ),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              serverIcon(
                                key,
                                size: 20,
                                color: selected ? p.accent : p.fg2,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: selected ? p.accent : p.fg3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final vaults =
        ref.watch(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    final allProfiles =
        ref.watch(profilesProvider).asData?.value ?? const <ProfileEntity>[];
    final jumpCandidates = allProfiles
        .where((item) => item.id != widget.profile.id)
        .toList();
    final effectiveJumpId = jumpCandidates.any((p) => p.id == _jumpProfileId)
        ? _jumpProfileId
        : null;
    final liveGroups = ref.watch(groupsProvider).asData?.value ?? widget.groups;
    final effectiveGroupId = liveGroups.any((g) => g.id == _groupId)
        ? _groupId
        : null;
    final effectiveVaultId = vaults.any((vault) => vault.id == _vaultId)
        ? _vaultId
        : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(_isNew ? '新服务器' : '编辑服务器'),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: '删除服务器',
              icon: const Icon(LucideIcons.trash2, size: 18),
              onPressed: _busy ? null : _delete,
            ),
          Padding(
            padding: const EdgeInsets.only(right: EizhuTokens.spaceXs),
            child: TextButton(
              onPressed: _busy ? null : _save,
              child: const Text('保存'),
            ),
          ),
        ],
      ),
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: ListView(
            padding: ezFadeScrollPadding(context),
            children: [
              const EzSectionHeader('连接'),
              EzPanel(
                child: Column(
                  children: [
                    EzTextField(
                      controller: _name,
                      label: '名称',
                      hint: '例如：生产 Web-01（留空默认主机地址）',
                      textInputAction: TextInputAction.next,
                      enabled: !_busy,
                    ),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: EzTextField(
                            controller: _host,
                            label: '主机',
                            hint: 'IP 地址或域名',
                            mono: true,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.next,
                            enabled: !_busy,
                          ),
                        ),
                        const SizedBox(width: EizhuTokens.spaceSm),
                        Expanded(
                          child: EzTextField(
                            controller: _port,
                            label: '端口',
                            hint: '22',
                            mono: true,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            enabled: !_busy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    EzTextField(
                      controller: _username,
                      label: '用户名',
                      hint: 'root',
                      mono: true,
                      textInputAction: TextInputAction.next,
                      enabled: !_busy,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              const EzSectionHeader('认证'),
              EzPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EzDropdownField<AuthType>(
                      label: '认证方式',
                      value: _authType,
                      items: const [
                        DropdownMenuItem(
                          value: AuthType.password,
                          child: Text('密码'),
                        ),
                        DropdownMenuItem(
                          value: AuthType.key,
                          child: Text('私钥'),
                        ),
                        DropdownMenuItem(
                          value: AuthType.vault,
                          child: Text('凭据库'),
                        ),
                        DropdownMenuItem(
                          value: AuthType.agent,
                          child: Text('Agent（暂不支持）'),
                        ),
                        DropdownMenuItem(
                          value: AuthType.none,
                          child: Text('无'),
                        ),
                      ],
                      onChanged: _busy
                          ? null
                          : (v) => setState(
                              () => _authType = v ?? AuthType.password,
                            ),
                    ),
                    if (_authType == AuthType.password) ...[
                      const SizedBox(height: EizhuTokens.spaceSm),
                      EzTextField(
                        controller: _password,
                        label: '密码',
                        hint: '输入 SSH 登录密码',
                        obscure: true,
                        obscureToggle: true,
                        enabled: !_busy,
                      ),
                    ],
                    if (_authType == AuthType.key) ...[
                      const SizedBox(height: EizhuTokens.spaceSm),
                      PrivateKeyField(controller: _privateKey, enabled: !_busy),
                      const SizedBox(height: EizhuTokens.spaceSm),
                      EzTextField(
                        controller: _passphrase,
                        label: '私钥口令（可选）',
                        hint: '私钥受密码保护时填写',
                        obscure: true,
                        obscureToggle: true,
                        enabled: !_busy,
                      ),
                    ],
                    if (_authType == AuthType.vault) ...[
                      const SizedBox(height: EizhuTokens.spaceSm),
                      if (vaults.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(EizhuTokens.spaceSm),
                          decoration: BoxDecoration(
                            color: p.inputFill,
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusLg,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '暂无可用凭据，先添加一个密码或私钥凭据。',
                                  style: TextStyle(fontSize: 13, color: p.fg3),
                                ),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => showVaultEditSheet(context),
                                child: const Text('新建凭据'),
                              ),
                            ],
                          ),
                        )
                      else
                        EzDropdownField<String>(
                          label: '选择凭据',
                          hint: '请选择凭据',
                          value: effectiveVaultId,
                          items: [
                            for (final v in vaults)
                              DropdownMenuItem(
                                value: v.id,
                                child: Text(
                                  '${v.name}（${v.username.isEmpty ? (v.type == VaultType.privateKey ? '私钥' : '密码') : v.username}）',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _busy
                              ? null
                              : (v) => setState(() => _vaultId = v),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              const EzSectionHeader('代理与跳板'),
              EzPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EzDropdownField<SshProxyType>(
                      label: '连接路径',
                      value: _proxyType,
                      items: [
                        for (final type in SshProxyType.values)
                          DropdownMenuItem(
                            value: type,
                            child: Text(type.label),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (v) {
                              final next = v ?? SshProxyType.direct;
                              setState(() {
                                _proxyType = next;
                                if (next == SshProxyType.http &&
                                    (_proxyPort.text.isEmpty ||
                                        _proxyPort.text == '1080')) {
                                  _proxyPort.text = '8080';
                                } else if (next == SshProxyType.socks5 &&
                                    (_proxyPort.text.isEmpty ||
                                        _proxyPort.text == '8080')) {
                                  _proxyPort.text = '1080';
                                }
                              });
                            },
                    ),
                    if (_proxyType == SshProxyType.jump) ...[
                      const SizedBox(height: EizhuTokens.spaceSm),
                      if (jumpCandidates.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(EizhuTokens.spaceSm),
                          decoration: BoxDecoration(
                            color: p.inputFill,
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusLg,
                            ),
                          ),
                          child: Text(
                            '请先保存至少一台可直连的跳板机服务器。',
                            style: TextStyle(fontSize: 13, color: p.fg3),
                          ),
                        )
                      else
                        EzDropdownField<String>(
                          label: '跳板机服务器',
                          hint: '选择作为跳板的服务器',
                          value: effectiveJumpId,
                          items: [
                            for (final item in jumpCandidates)
                              DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  '${item.name.isEmpty ? item.host : item.name}（${item.host}）',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _busy
                              ? null
                              : (v) => setState(() => _jumpProfileId = v),
                        ),
                    ],
                    if (_proxyType == SshProxyType.socks5 ||
                        _proxyType == SshProxyType.http) ...[
                      const SizedBox(height: EizhuTokens.spaceSm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: EzTextField(
                              controller: _proxyHost,
                              label: '代理主机',
                              hint: 'IP 地址或域名',
                              mono: true,
                              enabled: !_busy,
                            ),
                          ),
                          const SizedBox(width: EizhuTokens.spaceSm),
                          Expanded(
                            child: EzTextField(
                              controller: _proxyPort,
                              label: '端口',
                              hint: _proxyType == SshProxyType.http
                                  ? '8080'
                                  : '1080',
                              mono: true,
                              keyboardType: TextInputType.number,
                              enabled: !_busy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: EizhuTokens.spaceSm),
                      EzTextField(
                        controller: _proxyUser,
                        label: '代理用户名（可选）',
                        hint: '无认证可留空',
                        mono: true,
                        enabled: !_busy,
                      ),
                      const SizedBox(height: EizhuTokens.spaceSm),
                      EzTextField(
                        controller: _proxyPassword,
                        label: '代理密码（可选）',
                        hint: '无认证可留空',
                        obscure: true,
                        obscureToggle: true,
                        enabled: !_busy,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              const EzSectionHeader('其他'),
              EzPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EzDropdownField<String?>(
                      label: '分组',
                      value: effectiveGroupId,
                      items: [
                        const DropdownMenuItem(value: null, child: Text('不分组')),
                        for (final g in liveGroups)
                          DropdownMenuItem(
                            value: g.id,
                            child: Text(
                              g.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _groupId = v),
                    ),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    const EzFieldLabel('图标'),
                    Material(
                      color: p.inputFill,
                      borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          EizhuTokens.radiusLg,
                        ),
                        onTap: _busy ? null : _pickIcon,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: EizhuTokens.spaceSm + 2,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              serverIcon(_icon, size: 18, color: p.fg2),
                              const SizedBox(width: EizhuTokens.spaceSm),
                              Expanded(
                                child: Text(
                                  serverIconLabel(_icon),
                                  style: TextStyle(fontSize: 14, color: p.fg),
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 16,
                                color: p.fg4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    EzTextField(
                      controller: _note,
                      label: '备注',
                      hint: '用途、机房或维护说明（可选）',
                      maxLines: 3,
                      minLines: 2,
                      enabled: !_busy,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceLg),
              EzBusyButton(label: '保存', busy: _busy, onPressed: _save),
              const SizedBox(height: EizhuTokens.spaceLg),
            ],
          ),
        ),
      ),
    );
  }
}
