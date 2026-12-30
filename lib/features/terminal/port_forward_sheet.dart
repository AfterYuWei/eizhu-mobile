import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';
import 'port_forward.dart';
import 'session_registry.dart';

/// 在终端内管理当前 SSH 会话的本地 (-L) 与远端 (-R) 端口转发隧道。
Future<void> showPortForwardSheet(
  BuildContext context, {
  required ActiveSession session,
}) {
  return ezShowSheet<void>(
    context: context,
    title: '端口转发',
    builder: (_) => _PortForwardSheet(session: session),
  );
}

class _PortForwardSheet extends StatefulWidget {
  const _PortForwardSheet({required this.session});

  final ActiveSession session;

  @override
  State<_PortForwardSheet> createState() => _PortForwardSheetState();
}

class _PortForwardSheetState extends State<_PortForwardSheet> {
  PortForwardDirection _direction = PortForwardDirection.local;
  final _bindPort = TextEditingController();
  final _targetHost = TextEditingController(text: '127.0.0.1');
  final _targetPort = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _bindPort.dispose();
    _targetHost.dispose();
    _targetPort.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_busy) return;
    final client = widget.session.session.client;
    if (client == null) {
      setState(() => _error = '当前 SSH 会话未连接，无法建立隧道');
      return;
    }
    final bindPort = int.tryParse(_bindPort.text.trim());
    final targetHost = _targetHost.text.trim();
    final targetPort = int.tryParse(_targetPort.text.trim());
    if (bindPort == null || bindPort < 0 || bindPort > 65535) {
      setState(() => _error = '监听端口需为 0–65535（填 0 自动分配）');
      return;
    }
    if (targetHost.isEmpty) {
      setState(() => _error = '目标主机不能为空');
      return;
    }
    if (targetPort == null || targetPort < 1 || targetPort > 65535) {
      setState(() => _error = '目标端口需在 1–65535 之间');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_direction == PortForwardDirection.local) {
        await widget.session.forwards.addLocal(
          client: client,
          localPort: bindPort,
          remoteHost: targetHost,
          remotePort: targetPort,
        );
      } else {
        await widget.session.forwards.addRemote(
          client: client,
          remotePort: bindPort,
          localHost: targetHost,
          localPort: targetPort,
        );
      }
      _bindPort.clear();
      _targetPort.clear();
    } catch (error) {
      if (mounted) setState(() => _error = '建立转发失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: ListenableBuilder(
          listenable: widget.session.forwards,
          builder: (context, _) {
            final tunnels = widget.session.forwards.tunnels;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tunnels.isNotEmpty) ...[
                  const EzSectionHeader('运行中的隧道'),
                  for (final t in tunnels)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: EizhuTokens.spaceXs,
                      ),
                      child: EzPanel(
                        padding: EdgeInsets.zero,
                        color: p.elevated,
                        child: EzListRow(
                          icon: LucideIcons.arrowLeftRight,
                          iconColor: ext.green,
                          title: t.summary,
                          subtitle:
                              '${t.direction.label} · 活跃连接 ${t.activeConnections}',
                          subtitleMono: false,
                          showChevron: false,
                          trailing: IconButton(
                            tooltip: '停止转发',
                            icon: Icon(
                              LucideIcons.square,
                              size: 16,
                              color: ext.red,
                            ),
                            onPressed: () =>
                                widget.session.forwards.remove(t.id),
                          ),
                          borderRadius: BorderRadius.circular(
                            EizhuTokens.radiusLg,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: EizhuTokens.spaceMd),
                ],
                const EzSectionHeader('新建转发'),
                EzDropdownField<PortForwardDirection>(
                  label: '方向',
                  value: _direction,
                  items: [
                    for (final dir in PortForwardDirection.values)
                      DropdownMenuItem(value: dir, child: Text(dir.label)),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(
                          () => _direction = v ?? PortForwardDirection.local,
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  _direction.desc,
                  style: TextStyle(fontSize: 12, color: p.fg4),
                ),
                const SizedBox(height: EizhuTokens.spaceSm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: EzTextField(
                        controller: _bindPort,
                        label: _direction == PortForwardDirection.local
                            ? '本地监听端口'
                            : '远端监听端口',
                        hint: '如 8080 / 0',
                        mono: true,
                        keyboardType: TextInputType.number,
                        enabled: !_busy,
                      ),
                    ),
                    const SizedBox(width: EizhuTokens.spaceSm),
                    Expanded(
                      child: EzTextField(
                        controller: _targetPort,
                        label: '目标端口',
                        hint: '如 3306 / 80',
                        mono: true,
                        keyboardType: TextInputType.number,
                        enabled: !_busy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: EizhuTokens.spaceSm),
                EzTextField(
                  controller: _targetHost,
                  label: _direction == PortForwardDirection.local
                      ? '远端目标主机'
                      : '本地目标主机',
                  hint: '127.0.0.1 或内网地址',
                  mono: true,
                  enabled: !_busy,
                ),
                if (_error != null) ...[
                  const SizedBox(height: EizhuTokens.spaceSm),
                  EzErrorBar(_error!),
                ],
                const SizedBox(height: EizhuTokens.spaceMd),
                EzBusyButton(label: '启动转发', busy: _busy, onPressed: _add),
              ],
            );
          },
        ),
      ),
    );
  }
}
