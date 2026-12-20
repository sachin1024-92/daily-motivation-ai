import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What every entry point does before `runApp`.
void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicences();
}

/// Adds the licences of the bundled fonts to the app's licence page.
void _registerFontLicences() {
  const fonts = <String, String>{
    'Figtree': 'assets/licenses/Figtree-OFL.txt',
    'Fraunces': 'assets/licenses/Fraunces-OFL.txt',
    'Baloo 2': 'assets/licenses/Baloo2-OFL.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry<String, String> font in fonts.entries) {
      final text = await rootBundle.loadString(font.value);
      yield LicenseEntryWithLineBreaks(<String>[font.key], text);
    }
  });
}
