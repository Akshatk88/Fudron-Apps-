import 'package:flutter/widgets.dart';
import '../../../generated/l10n/app_localizations.dart';

/// English strings, used when no [Localizations] is in scope (bare test
/// harnesses) so text lookups never throw.
final AppLocalizations _fallbackL10n = lookupAppLocalizations(
  const Locale('en'),
);

AppLocalizations? _currentL10n;

/// Localized strings for code that has no [BuildContext] — view models,
/// services, validators.
AppLocalizations get appL10n => _currentL10n ?? _fallbackL10n;

/// Called by the MaterialApp builder whenever the active localizations change.
void setAppL10n(AppLocalizations? l10n) {
  if (l10n != null) _currentL10n = l10n;
}

extension LocalizationsExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _fallbackL10n;
  AppLocalizations get localization =>
      AppLocalizations.of(this) ?? _fallbackL10n;
}
