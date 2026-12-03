import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/config/brand.dart';

void main() {
  test('links are built from the app id and the website', () {
    expect(Brand.appName, 'Momentum');
    expect(Brand.applicationId, 'app.momentumcoach');
    expect(Brand.playStoreUrl,
        'https://play.google.com/store/apps/details?id=app.momentumcoach');
    expect(Brand.websiteUrl, 'https://sachin1024-92.github.io/momentum/');
    expect(Brand.privacyUrl,
        'https://sachin1024-92.github.io/momentum/privacy.html');
    expect(Brand.termsUrl, 'https://sachin1024-92.github.io/momentum/terms.html');
  });

  test('the Android build uses the same app id and name', () {
    // flutter test runs from the project root.
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "${Brand.applicationId}"'));
    expect(gradle, contains('namespace = "${Brand.applicationId}"'));
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:label="${Brand.appName}"'));
  });
}
