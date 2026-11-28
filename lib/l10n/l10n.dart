import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

/// Rode `flutter gen-l10n` após editar `lib/l10n/app_pt.arb`.
extension AppL10n on BuildContext {
  /// Fora de um MaterialApp configurado (testes isolados), usa pt-BR.
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? strings;
}

/// Fallback para código sem `BuildContext`.
final AppLocalizations strings = lookupAppLocalizations(const Locale('pt'));
