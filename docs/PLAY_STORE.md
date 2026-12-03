# Publishing Momentum on Google Play

What is done in this repo, and what is left. Items marked **(you)** need the
account owner: they involve payments, identity checks, passwords or legal
agreements.

## Done in this repo

- Android project for `app.momentumcoach`, built with Flutter 3.50.1:
  compileSdk and targetSdk 36, minSdk 24.
- Release signing from `android/key.properties` (git-ignored). Without that
  file, release builds fall back to the debug key: fine for testing, but they
  can't be uploaded to Play.
- CI builds a test APK on every push. When the four signing secrets below are
  set, it also builds a signed App Bundle (`.aab`) for Play.
- A privacy policy and terms, in English and Hindi, in [`website/`](../website).

## Google Play rules that apply now

- **Target API level.** Since 31 August 2026, new apps and updates must
  target Android 16 (API 36). This app does
  ([Google's help page](https://support.google.com/googleplay/android-developer/answer/11926878)).
- **Play Billing.** New apps and updates that sell anything must use Play
  Billing Library 8 or newer
  ([deprecation schedule](https://developer.android.com/google/play/billing/play-developer-apis-deprecations)).
  The app has no purchases yet. When Momentum Pro is added, use an
  `in_app_purchase` version built on Billing 8+.
- **Closed testing (you).** Personal developer accounts created after
  13 November 2023 must run a closed test with at least 12 testers for 14 days
  before they can apply for production. This is the longest step, so start it
  early.

## Before the first upload

1. **Play Console account (you).** Sign in at play.google.com/console, pay the
   one-time USD 25 fee and complete identity verification.
2. **Upload key (you).** Create it once and keep it, and its passwords, out of
   the repo:

   ```bash
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks > upload-keystore.b64   # macOS: base64 -i upload-keystore.jks
   ```

   In GitHub, open **Settings → Secrets and variables → Actions** and add:
   `ANDROID_KEYSTORE_BASE64` (the contents of the `.b64` file),
   `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (`upload`) and
   `ANDROID_KEY_PASSWORD`. The next CI run attaches a signed `.aab`. Turn on
   Play App Signing when you upload it. Back the keystore up somewhere safe:
   if it's lost, you have to go through Google's upload-key reset.
3. **App id.** `app.momentumcoach` becomes permanent with the first upload.
4. **Privacy policy URL.** `https://sachin1024-92.github.io/momentum/privacy.html`
   once the website is live (see "Website hosting" below). First replace the
   placeholder support email marked `TODO(owner)` in `website/privacy.html`
   and `website/terms.html`.
5. **Store listing.** Title, short and full description (English and Hindi),
   a 512×512 icon, a 1024×500 feature graphic and at least 2 phone
   screenshots. The app still uses the default Flutter icon; replace it before
   release.
6. **Console forms (you).** Data safety, content rating, target audience, ads
   declaration (no ads yet).

## Data safety answers (from the current code)

- **Habits, reminder times and settings** stay on the device
  (SharedPreferences). Nothing is collected by default.
- **Coach chat.** Only when the app is built with `COACH_API_URL`, messages are
  sent to the Momentum coach server, which forwards them to xAI to generate a
  reply. The server doesn't store message contents. Cloud Run's automatic
  request logs keep the client IP and user agent (30 days by default). The
  server keeps IPs in memory only for rate limiting. Declare this as user
  messages, shared with a service provider and processed ephemerally; data
  encrypted in transit.
- **Permissions:** `INTERNET`, `POST_NOTIFICATIONS` (asked only when a reminder
  is switched on), `RECEIVE_BOOT_COMPLETED` (to restore reminders after a
  restart) and `VIBRATE` (added by the notifications plugin). There is no
  exact-alarm permission: reminders use inexact scheduling.
- No account, no analytics, no ads, no purchases yet.

## Website hosting

GitHub Pages only publishes from a **private** repository on a paid GitHub
plan. Options while the code repo stays private:

- **Separate public repo for the site.** Copy `website/` into a public repo,
  for example `momentum-site`, and use `.github/workflows/pages.yml` there.
  The code stays private.
- **User site.** Put it in a public `sachin1024-92.github.io` repo under
  `momentum/`. As a bonus, `app-ads.txt` and `robots.txt` at that repo's root
  are then read by AdMob and search engines, which a `/momentum/` project path
  can't offer.
- **Netlify or Cloudflare Pages** can deploy from a private repo on their free
  tiers. Update the site's base URL (see `website/README.md`) if you use
  their address.

## Still missing

App icon and store graphics, screenshots, the Hindi version of the app,
Momentum Pro (Billing 8+, with server-side purchase checks) and ads (AdMob
with the consent form). These are planned; see the README roadmap.

## Do not ship

- An xAI or other AI-provider key inside the app. The app only knows the coach
  server's URL. The key lives on the server (see `server/README.md`).
- A release built without `key.properties`. It's signed with the debug key,
  and Play rejects it.
