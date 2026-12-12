import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:momentum/l10n/app_localizations.dart';

/// The translations the app needs: its own messages plus the built-in
/// wording of Material and Cupertino widgets (date pickers, tooltips, …).
///
/// Use this, not the generated `AppLocalizations.localizationsDelegates`:
/// that list still names the Material and Cupertino delegates from
/// flutter_localizations, which the widgets in material_ui do not read, so
/// any language but English would have no widget wording at all.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
