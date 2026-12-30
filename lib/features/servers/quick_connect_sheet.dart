import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/models/entities.dart';
import '../../core/ui/widgets.dart';
import '../common/data_providers.dart';
import '../common/mutations.dart';
import '../terminal/session_registry.dart';

/// 解析 `user@host:port` / `host:port` / `user@host` / `host` 快速连接字符串。
({String username, String host, int port})? parseQuickConnectTarget(
  String raw,
) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  if (text.startsWith('ssh ')) text = text.substring(4).trim();
  var username = 'root';
  final at = text.indexOf('@');
  if (at > 0) {
    username = text.substring(0, at).trim();
    text = text.substring(at + 1).trim();
  }
  if (text.isEmpty) return null;
  var host = text;
  var port = 22;
  // IPv6 bracket form: [::1]:2222
  if (text.startsWith('[')) {
    final end = text.indexOf(']');
    if (end <= 1) return null;
    host = text.substring(1, end);
    if (end + 1 < text.length && text[end + 1] == ':') {
      final parsed = int.tryParse(text.substring(end + 2));
      if (parsed == null || parsed < 1 || parsed > 65535) return null;
      port = parsed;
    }
  } else {
    final colon = text.lastIndexOf(':');
    if (colon > 0 && text.indexOf(':') == colon) {
      final parsed = int.tryParse(text.substring(colon + 1));
      if (parsed == null || parsed < 1 || parsed > 65535) return null;
      host = text.substring(0, colon).trim();
      port = parsed;
    }
  }
  if (host.isEmpty) return null;
  return (
    username: username.isEmpty ? 'root' : username,
    host: host,
    port: port,
  );
}

/// 打开快速连接底部弹层。
Future<void> showQuickConnectSheet(BuildContext context) {
  return ezShowSheet<void>(
    context: context,
    title: '快速连接',
    builder: (_) => const _QuickConnectSheet(),
  );
}

class _QuickConnectSheet extends ConsumerStatefulWidget {
  const _QuickConnectSheet();

  @override
  ConsumerState<_QuickConnectSheet> createState() => _QuickConnectSheetState();
}

class _QuickConnectSheetState extends ConsumerState<_QuickConnectSheet> {
  static const _uuid = Uuid();
  final _target = TextEditingController();
  final _password = TextEditingController();
  AuthType _authType = AuthType.password;
  String? _vaultId;
  bool _saveProfile = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _target.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_busy) return;
    final parsed = parseQuickConnectTarget(_target.text);
    if (parsed == null) {
      setState(() => _error = '请输入有效地址，如 root@10.0.1.10 或 host:2222');
      return;
    }
    final vaults =
        ref.read(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    if (_authType == AuthType.vault &&
        (_vaultId == null || !vaults.any((v) => v.id == _vaultId))) {
      setState(() => _error = '请选择一个凭据');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final inline = _authType == AuthType.password
          ? Credential(password: _password.text)
          : null;
      final String targetId;
      if (_saveProfile) {
        final newId = _uuid.v4();
        final draft = emptyProfile.copyWith();
        await ItemMutations.saveProfile(
          ref,
          ProfileEntity(
            id: '',
            name: parsed.host,
            host: parsed.host,
            port: parsed.port,
            username: parsed.username,
            authType: _authType,
            vaultId: _vaultId,
            inlineCredential: inline,
            tags: draft.tags,
            options: '',
            note: '',
            sortOrder: 0,
            createdAt: '',
            updatedAt: '',
          ),
          name: parsed.host,
          host: parsed.host,
          port: parsed.port,
          username: parsed.username,
          authType: _authType,
          vaultId: _vaultId,
          inlineCredential: inline,
          tags: const [],
          note: '',
          options: '',
        );
        // 等待列表刷新后取刚保存的条目（若来不及则退回临时会话）。
        final latest =
            ref.read(profilesProvider).asData?.value ?? const <ProfileEntity>[];
        final match = latest
            .where(
              (p) =>
                  p.host == parsed.host &&
                  p.port == parsed.port &&
                  p.username == parsed.username,
            )
            .lastOrNull;
        if (match != null) {
          targetId = match.id;
        } else {
          targetId = ref
              .read(sessionRegistryProvider.notifier)
              .registerEphemeral(_buildEphemeral(newId, parsed, inline));
        }
      } else {
        targetId = ref
            .read(sessionRegistryProvider.notifier)
            .registerEphemeral(
              _buildEphemeral('quick-${_uuid.v4()}', parsed, inline),
            );
      }
      if (mounted) {
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        router.go('/terminal/${Uri.encodeComponent(targetId)}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ProfileEntity _buildEphemeral(
    String id,
    ({String username, String host, int port}) parsed,
    Credential? inline,
  ) => ProfileEntity(
    id: id,
    name: parsed.host,
    host: parsed.host,
    port: parsed.port,
    username: parsed.username,
    authType: _authType,
    vaultId: _authType == AuthType.vault ? _vaultId : null,
    inlineCredential: inline,
    tags: const [],
    options: '',
    note: '',
    sortOrder: 0,
    createdAt: '',
    updatedAt: '',
  );

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final vaults =
        ref.watch(vaultsProvider).asData?.value ?? const <VaultEntity>[];
    final effectiveVault = vaults.any((v) => v.id == _vaultId)
        ? _vaultId
        : null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EzTextField(
              controller: _target,
              label: '目标地址',
              hint: 'user@192.168.1.10:22',
              mono: true,
              autofocus: true,
              textInputAction: TextInputAction.next,
              enabled: !_busy,
            ),
            const SizedBox(height: EizhuTokens.spaceSm),
            EzDropdownField<AuthType>(
              label: '认证方式',
              value: _authType,
              items: [
                const DropdownMenuItem(
                  value: AuthType.password,
                  child: Text('密码'),
                ),
                if (vaults.isNotEmpty)
                  const DropdownMenuItem(
                    value: AuthType.vault,
                    child: Text('凭据库'),
                  ),
                const DropdownMenuItem(
                  value: AuthType.none,
                  child: Text('无密码'),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _authType = v ?? AuthType.password),
            ),
            if (_authType == AuthType.password) ...[
              const SizedBox(height: EizhuTokens.spaceSm),
              EzTextField(
                controller: _password,
                label: '密码',
                hint: '输入 SSH 登录密码',
                obscure: true,
                obscureToggle: true,
                onSubmitted: (_) => _connect(),
                enabled: !_busy,
              ),
            ],
            if (_authType == AuthType.vault && vaults.isNotEmpty) ...[
              const SizedBox(height: EizhuTokens.spaceSm),
              EzDropdownField<String>(
                label: '选择凭据',
                hint: '请选择凭据',
                value: effectiveVault,
                items: [
                  for (final v in vaults)
                    DropdownMenuItem(value: v.id, child: Text(v.name)),
                ],
                onChanged: _busy ? null : (v) => setState(() => _vaultId = v),
              ),
            ],
            const SizedBox(height: EizhuTokens.spaceXs),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '同时保存到服务器列表',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: p.fg,
                ),
              ),
              subtitle: Text(
                '关闭时仅建立临时会话，不写入列表',
                style: TextStyle(fontSize: 12.5, color: p.fg4),
              ),
              value: _saveProfile,
              onChanged: _busy ? null : (v) => setState(() => _saveProfile = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: EizhuTokens.spaceXs),
              EzErrorBar(_error!),
            ],
            const SizedBox(height: EizhuTokens.spaceMd),
            EzBusyButton(label: '立即连接', busy: _busy, onPressed: _connect),
          ],
        ),
      ),
    );
  }
}
