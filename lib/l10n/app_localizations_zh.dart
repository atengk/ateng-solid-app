// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Ateng Solid';

  @override
  String get brandSubtitle => '跨平台原生 C 端会员骨架';

  @override
  String get shellReadyHint => '工程基线已就绪，支持深浅色与双语切换';

  @override
  String get themeLightLabel => '浅色';

  @override
  String get themeDarkLabel => '深色';

  @override
  String get themeSystemLabel => '跟随系统';

  @override
  String get languageZhLabel => '简体中文';

  @override
  String get languageEnLabel => 'English';
}
