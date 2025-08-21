import 'package:flutter/widgets.dart';

import 'gen/app_localizations.dart';

export 'package:nubank_shortener/l10n/gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
