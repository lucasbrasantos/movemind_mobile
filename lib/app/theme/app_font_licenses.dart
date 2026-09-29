import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerAppFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final entry in {
      'Montserrat': 'assets/fonts/montserrat/OFL.txt',
      'Be Vietnam Pro': 'assets/fonts/be-vietnam-pro/OFL.txt',
    }.entries) {
      yield LicenseEntryWithLineBreaks([
        entry.key,
      ], await rootBundle.loadString(entry.value));
    }
  });
}
