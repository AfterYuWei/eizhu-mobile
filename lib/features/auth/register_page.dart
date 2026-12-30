import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/api/errors.dart';
import '../../core/ui/widgets.dart';

/// 主密码客户端策略：8–128 字符，至少大写、小写、数字、符号。
class MasterPasswordPolicy {
  static bool satisfied(String password) =>
      password.length >= 8 &&
      password.length <= 128 &&
      password.contains(RegExp(r'[A-Z]')) &&
      password.contains(RegExp(r'[a-z]')) &&
      password.contains(RegExp(r'[0-9]')) &&
      password.contains(RegExp(r'[^A-Za-z0-9]'));

  static String? validate(String password) {
    if (password.length < 8) return '至少 8 个字符';
    if (password.length > 128) return '最多 128 个字符';
    if (!password.contains(RegExp(r'[A-Z]'))) return '需包含大写字母';
    if (!password.contains(RegExp(r'[a-z]'))) return '需包含小写字母';
    if (!password.contains(RegExp(r'[0-9]'))) return '需包含数字';
    if (!password.contains(RegExp(r'[^A-Za-z0-9]'))) return '需包含符号';
    return null;
  }
}

/// 注册向导：邮箱验证码 → 设置主密码。
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  int _step = 0; // 0 邮箱 → 1 验证码 → 2 主密码
  String? _challengeId;
  String? _ticket;
  int _cooldown = 0;
  Timer? _timer;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldown = seconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_cooldown <= 0) {
        t.cancel();
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = '请输入有效邮箱');
      return;
    }
    await _run(() async {
      final api = ref.read(apiBundleProvider).accountApi;
      final challenge = await api.registrationSend(email);
      _challengeId = challenge.challengeId;
      setState(() {
        _step = 1;
        _error = null;
      });
      _startCooldown(challenge.retryAfterSeconds);
    });
  }

  Future<void> _verifyCode() async {
    final code = _code.text.trim();
    if (code.length != 6) {
      setState(() => _error = '验证码为 6 位数字');
      return;
    }
    await _run(() async {
      final api = ref.read(apiBundleProvider).accountApi;
      _ticket = await api.registrationVerify(
        email: _email.text.trim(),
        challengeId: _challengeId!,
        code: code,
      );
      setState(() {
        _step = 2;
        _error = null;
      });
    });
  }

  Future<void> _createAccount() async {
    final password = _password.text;
    final policyError = MasterPasswordPolicy.validate(password);
    if (policyError != null) {
      setState(() => _error = policyError);
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = '两次输入的主密码不一致');
      return;
    }
    await _run(() async {
      final bundle = ref.read(apiBundleProvider);
      final session = ref.read(sessionControllerProvider.notifier);
      await session.prepareLogin();
      final user = await bundle.authService.createAccount(
        email: _email.text.trim(),
        ticket: _ticket!,
        masterPassword: password,
      );
      await session.onLogin(user);
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      setState(
        () => _error = switch (e.code) {
          'INVALID_EMAIL_CODE' => '验证码不正确或已过期',
          'ACCOUNT_SETUP_REQUIRED' => '管理后台尚未完成首次安装',
          'RATE_LIMITED' => '操作过于频繁，请稍后再试',
          'INVALID_CREDENTIALS' => '凭据无效',
          'NETWORK' => '网络不可用，请检查连接',
          _ => e.message,
        },
      );
    } catch (e) {
      setState(() => _error = '操作失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final canPop = Navigator.of(context).canPop();
    final pwd = _password.text;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('注册新账号')),
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: SingleChildScrollView(
            padding: ezFadeScrollPadding(
              context,
              horizontal: 28,
              top: 12,
              bottom: 28,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 步骤条：已过/当前为强调色，未到为发丝灰。
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: Container(
                              height: 3,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: i <= _step ? p.accent : p.hover,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: EizhuTokens.spaceLg),
                    if (_step == 0) ...[
                      Text(
                        '输入邮箱，我们将发送验证码',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: EizhuTokens.spaceMd),
                      EzTextField(
                        controller: _email,
                        label: '邮箱',
                        hint: 'name@example.com',
                        mono: true,
                        prefixIcon: LucideIcons.atSign,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.email],
                        onSubmitted: (_) => _sendCode(),
                        enabled: !_busy,
                      ),
                    ],
                    if (_step == 1) ...[
                      Text(
                        '验证码已发送至 ${_email.text.trim()}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: EizhuTokens.spaceMd),
                      TextFormField(
                        controller: _code,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        enabled: !_busy,
                        style: EizhuTheme.mono(
                          context,
                          size: 22,
                          weight: FontWeight.w600,
                          color: p.fg,
                        ),
                        decoration:
                            InputDecoration(
                              counterText: '',
                              hintStyle: TextStyle(color: p.fg5),
                              hintText: '······',
                            ).copyWith(
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                      ),
                      const SizedBox(height: EizhuTokens.spaceXs),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton(
                          onPressed: (_busy || _cooldown > 0)
                              ? null
                              : _sendCode,
                          child: Text(
                            _cooldown > 0 ? '重新发送（${_cooldown}s）' : '重新发送验证码',
                          ),
                        ),
                      ),
                    ],
                    if (_step == 2) ...[
                      Text(
                        '设置主密码',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '主密码用于加密你的全部数据，服务器无法存储或找回。'
                        '忘记主密码将无法解密云端数据。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: EizhuTokens.spaceMd),
                      EzTextField(
                        controller: _password,
                        label: '主密码',
                        hint: '8–128 位，包含大小写、数字与符号',
                        obscure: true,
                        obscureToggle: true,
                        onChanged: (_) => setState(() {}),
                        enabled: !_busy,
                      ),
                      const SizedBox(height: EizhuTokens.spaceXs),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _PolicyTag(
                            '8+ 位',
                            met: pwd.length >= 8 && pwd.length <= 128,
                          ),
                          _PolicyTag(
                            '大写字母',
                            met: pwd.contains(RegExp(r'[A-Z]')),
                          ),
                          _PolicyTag(
                            '小写字母',
                            met: pwd.contains(RegExp(r'[a-z]')),
                          ),
                          _PolicyTag('数字', met: pwd.contains(RegExp(r'[0-9]'))),
                          _PolicyTag(
                            '符号',
                            met: pwd.contains(RegExp(r'[^A-Za-z0-9]')),
                          ),
                        ],
                      ),
                      const SizedBox(height: EizhuTokens.spaceSm),
                      EzTextField(
                        controller: _confirm,
                        label: '确认主密码',
                        hint: '再次输入主密码',
                        obscure: true,
                        obscureToggle: true,
                        onSubmitted: (_) => _createAccount(),
                        enabled: !_busy,
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: EizhuTokens.spaceMd),
                      EzErrorBar(_error!),
                    ],
                    const SizedBox(height: EizhuTokens.spaceLg),
                    EzBusyButton(
                      label: switch (_step) {
                        0 => '发送验证码',
                        1 => '验证',
                        _ => '创建账号',
                      },
                      busy: _busy,
                      onPressed: _busy
                          ? null
                          : switch (_step) {
                              0 => _sendCode,
                              1 => _verifyCode,
                              _ => _createAccount,
                            },
                    ),
                    const SizedBox(height: EizhuTokens.spaceXs),
                    if (_step == 0)
                      TextButton(
                        onPressed: _busy ? null : () => context.go('/login'),
                        child: const Text('已有账号？返回登录'),
                      ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              if (canPop) {
                                Navigator.of(context).pop();
                              } else {
                                context.go('/');
                              }
                            },
                      child: const Text('继续离线使用'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PolicyTag extends StatelessWidget {
  const _PolicyTag(this.label, {required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    final ext = EizhuExt.of(context);
    final color = met ? ext.green : p.fg4;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: met ? ext.greenBg : p.elevated,
        borderRadius: BorderRadius.circular(EizhuTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? LucideIcons.check : LucideIcons.circle,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
