import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/ui/widgets.dart';
import 'ssh_session.dart';

class HostKeyReview extends StatefulWidget {
  const HostKeyReview({super.key, required this.issue, required this.onTrust});

  final SshHostKeyException issue;
  final Future<void> Function() onTrust;

  @override
  State<HostKeyReview> createState() => _HostKeyReviewState();
}

class _HostKeyReviewState extends State<HostKeyReview> {
  bool _busy = false;
  String? _error;

  Future<void> _trust() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onTrust();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is SshConnectException
              ? error.message
              : '无法保存主机指纹',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.lightImpact();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已复制主机指纹')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    final changed = issue.expected != null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: changed ? ext.redBg : ext.yellowBg,
                    borderRadius: BorderRadius.circular(EizhuTokens.radiusXl),
                  ),
                  child: Icon(
                    changed ? LucideIcons.shieldAlert : LucideIcons.shieldCheck,
                    size: 26,
                    color: changed ? ext.red : ext.yellow,
                  ),
                ),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              Text(
                issue.message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                changed
                    ? '服务器身份与此前保存的记录不一致，可能遭遇中间人攻击或服务器已重装系统。'
                    : '首次连接此主机，请与管理员提供的指纹核对后再确认信任。',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 1.5, color: p.fg3),
              ),
              const SizedBox(height: EizhuTokens.spaceMd),
              EzPanel(
                radius: EizhuTokens.radiusXl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${issue.host}:${issue.port}',
                            style: EizhuTheme.mono(
                              context,
                              size: 13,
                              weight: FontWeight.w600,
                              color: p.fg,
                            ),
                          ),
                        ),
                        EzStatusPill(issue.type, color: p.fg3),
                      ],
                    ),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    EzFieldLabel(changed ? '当前收到的指纹' : '主机指纹'),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SelectableText(
                            issue.fingerprint,
                            style: EizhuTheme.mono(
                              context,
                              size: 12.5,
                              color: changed ? ext.red : p.fg2,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '复制指纹',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _copy(issue.fingerprint),
                          icon: Icon(LucideIcons.copy, size: 16, color: p.fg4),
                        ),
                      ],
                    ),
                    if (issue.expected case final expected?) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: EizhuTokens.spaceXs,
                        ),
                        child: Divider(),
                      ),
                      const EzFieldLabel('已保存的指纹'),
                      SelectableText(
                        expected,
                        style: EizhuTheme.mono(
                          context,
                          size: 12.5,
                          color: p.fg3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: EizhuTokens.spaceSm),
                EzErrorBar(error),
              ],
              const SizedBox(height: EizhuTokens.spaceMd),
              if (!changed)
                EzBusyButton(label: '信任并连接', busy: _busy, onPressed: _trust)
              else
                Text(
                  '为保障安全，连接已自动拦截。请向服务器管理员核实指纹变更原因。',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: ext.redDeep),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
