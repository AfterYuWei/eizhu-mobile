import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/api/errors.dart';
import '../../core/ui/widgets.dart';

/// 主密码登录页。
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
      final session = ref.read(sessionControllerProvider.notifier);
      final auth = ref.read(apiBundleProvider).authService;
      await session.prepareLogin();
      final user = await auth.login(
        email: _email.text.trim(),
        masterPassword: _password.text,
      );
      await session.onLogin(user);
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    } catch (e) {
      if (mounted) setState(() => _error = '登录失败：$e');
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
    final theme = Theme.of(context);
    final p = EizhuPalette.of(context);
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      extendBodyBehindAppBar: canPop,
      appBar: canPop ? AppBar() : null,
      body: Builder(
        builder: (context) => EzEdgeFade(
          child: Center(
            child: SingleChildScrollView(
              padding: ezFadeScrollPadding(
                context,
                horizontal: 28,
                top: 20,
                bottom: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(
                              EizhuTokens.radiusXl,
                            ),
                          ),
                          child: Icon(
                            LucideIcons.squareTerminal,
                            size: 26,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: EizhuTokens.spaceMd),
                      Text('登录 Eizhu', style: theme.textTheme.displaySmall),
                      const SizedBox(height: 6),
                      Text(
                        '使用账号与主密码解锁端到端加密云空间',
                        style: TextStyle(fontSize: 13.5, color: p.fg3),
                      ),
                      const SizedBox(height: EizhuTokens.spaceLg),
                      EzTextField(
                        controller: _email,
                        label: '邮箱',
                        hint: 'name@example.com',
                        mono: true,
                        prefixIcon: LucideIcons.atSign,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? '请输入邮箱' : null,
                        enabled: !_busy,
                      ),
                      const SizedBox(height: EizhuTokens.spaceMd),
                      EzTextField(
                        controller: _password,
                        label: '主密码',
                        hint: '输入主密码',
                        prefixIcon: LucideIcons.keyRound,
                        obscure: true,
                        obscureToggle: true,
                        textInputAction: TextInputAction.done,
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
                      const SizedBox(height: EizhuTokens.spaceLg),
                      EzBusyButton(
                        label: '登录',
                        busy: _busy,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: EizhuTokens.spaceSm),
                      TextButton(
                        onPressed: _busy ? null : () => context.go('/register'),
                        child: const Text('没有账号？注册新账号'),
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
      ),
    );
  }
}
