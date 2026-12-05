import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EizhuTokens.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                issue.message,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text('${issue.host}:${issue.port} · ${issue.type}'),
              SelectableText(issue.fingerprint),
              const SizedBox(height: 12),
              if (issue.expected case final expected?) ...[
                const Text('已保存的指纹'),
                SelectableText(expected),
                const Text('请向服务器管理员核实变更。'),
              ] else ...[
                const Text('请与服务器管理员提供的指纹核对，再确认信任。'),
                const SizedBox(height: 12),
                EzBusyButton(label: '信任并连接', busy: _busy, onPressed: _trust),
              ],
              if (_error case final error?) EzErrorBar(error),
            ],
          ),
        ),
      ),
    );
  }
}
