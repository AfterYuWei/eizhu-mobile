import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/api/errors.dart';
import '../../core/ui/widgets.dart';

/// 主密码登录页：mono eyebrow + 墨色主按钮，对齐桌面 AccountDialog 风格。
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref.read(apiBundleProvider).authService.login(
            email: _email.text.trim(),
            masterPassword: _password.text,
          );
      await ref.read(sessionControllerProvider.notifier).onLogin(user);
    } on ApiError catch (e) {
      setState(() => _error = _friendly(e));
    } catch (e) {
      setState(() => _error = '登录失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendly(ApiError e) => switch (e.code) {
        'INVALID_CREDENTIALS' => '邮箱或主密码不正确',
        'ACCOUNT_DISABLED' => '账号已被禁用，请联系管理员',
        'EMAIL_NOT_VERIFIED' => '邮箱尚未验证，请先完成邮箱验证',
        'RATE_LIMITED' => '尝试过于频繁，请稍后再试',
        'NETWORK' => '网络不可用，请检查连接',
        _ => e.message,
      };

  @override
  Widget build(BuildContext context) {
    final p = EizhuPalette.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      margin: const EdgeInsets.only(bottom: EizhuTokens.spaceSm),
                      decoration: BoxDecoration(
                        color: p.fg,
                        borderRadius: BorderRadius.circular(EizhuTokens.radiusLg),
                      ),
                      child: const Icon(LucideIcons.squareTerminal,
                          size: 26, color: Color(0xFFFFFFFF)),
                    ),
                    Text('EIZHU',
                        style: EizhuTheme.mono(context,
                            size: 11, weight: FontWeight.w600, color: p.fg4)),
                    const SizedBox(height: 6),
                    Text('登录 Eizhu',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: EizhuTokens.spaceXl),
                    EzTextField(
                      controller: _email,
                      label: '邮箱',
                      mono: true,
                      prefixIcon: LucideIcons.atSign,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? '请输入邮箱' : null,
                      enabled: !_busy,
                    ),
                    const SizedBox(height: EizhuTokens.spaceMd),
                    EzTextField(
                      controller: _password,
                      label: '主密码',
                      prefixIcon: LucideIcons.keyRound,
                      obscure: true,
                      obscureToggle: true,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      validator: (v) =>
                          v == null || v.isEmpty ? '请输入主密码' : null,
                      enabled: !_busy,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: EizhuTokens.spaceMd),
                      EzErrorBar(_error!),
                    ],
                    const SizedBox(height: EizhuTokens.spaceMd),
                    EzBusyButton(label: '解锁', busy: _busy, onPressed: _submit),
                    const SizedBox(height: EizhuTokens.spaceSm),
                    TextButton(
                      onPressed: _busy ? null : () => context.go('/register'),
                      child: const Text('没有账号？注册新账号'),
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
