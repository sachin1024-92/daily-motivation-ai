/// The app's name, store id and public links, in one place.
///
/// The application id must match `applicationId` in
/// android/app/build.gradle.kts. It is permanent once a build has been
/// uploaded to Google Play.
class Brand {
  const Brand._();

  static const appName = 'Momentum';
  static const proName = 'Momentum Pro';
  static const applicationId = 'app.momentumcoach';
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$applicationId';

  /// The GitHub Pages site built from website/ (see tools/site/README.md).
  static const websiteUrl = 'https://sachin1024-92.github.io/momentum/';
  static const privacyUrl = '${websiteUrl}privacy.html';
  static const termsUrl = '${websiteUrl}terms.html';

  /// Where a subscriber manages or cancels Momentum Pro on Google Play.
  static const manageSubscriptionUrl =
      'https://play.google.com/store/account/subscriptions'
      '?package=$applicationId';
}
