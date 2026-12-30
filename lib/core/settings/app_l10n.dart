import 'package:flutter/widgets.dart';

import 'app_settings.dart';

/// 轻量中英文双语文案工具：根据当前 [Locale] 自动返回简体中文或英文。
class AppL10n {
  const AppL10n(this.isEn);

  final bool isEn;

  static AppL10n of(BuildContext context, [AppLanguage? pref]) {
    if (pref == AppLanguage.en) return const AppL10n(true);
    if (pref == AppLanguage.zh) return const AppL10n(false);
    final locale = Localizations.maybeLocaleOf(context);
    return AppL10n(locale?.languageCode == 'en');
  }

  String t(String zh, String en) => isEn ? en : zh;
}
