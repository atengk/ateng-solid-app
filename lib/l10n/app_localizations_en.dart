// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Ateng Solid';

  @override
  String get brandSubtitle => 'Cross-platform native C-end member skeleton';

  @override
  String get shellReadyHint =>
      'Foundation baseline is ready with Light/Dark theme and bilingual support';

  @override
  String get themeLightLabel => 'Light';

  @override
  String get themeDarkLabel => 'Dark';

  @override
  String get themeSystemLabel => 'System';

  @override
  String get languageZhLabel => '简体中文';

  @override
  String get languageEnLabel => 'English';
}
