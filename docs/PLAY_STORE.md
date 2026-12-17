# Publishing Momentum on Google Play

What is done in this repo, and what is left. Items marked **(you)** need the
account owner: they involve payments, identity checks, passwords or legal
agreements.

## Done in this repo

- Android project for `app.momentumcoach`, built with Flutter 3.50.1:
  compileSdk and targetSdk 36, minSdk 26 (Android 8.0; needed by the
  on-device model library).
- The app in English and Hindi, an adaptive app icon, a home screen widget,
  and store listing text in both languages in
  [`docs/store-listing/`](store-listing).
- Momentum Pro (Google Play subscription, Billing Library 9) and AdMob banner
  ads with Google's consent form. Both stay switched off until you add your
  own IDs; see "Earning money" below.
- Release signing from `android/key.properties` (git-ignored). Without that
  file, release builds fall back to the debug key: fine for testing, but they
  can't be uploaded to Play.
- CI builds a test APK on every push. When the signing secrets below are
  set, it also builds a signed App Bundle (`.aab`) for Play.
- A privacy policy and terms, in English and Hindi, in [`website/`](../website).
- A **Report** button under every AI reply in the coach chat, which Google
  Play requires (see "AI-generated content" below). Reports arrive in the
  coach server's log.

## Google Play rules that apply now

- **Target API level.** Since 31 August 2026, new apps and updates must
  target Android 16 (API 36). This app does
  ([Google's help page](https://support.google.com/googleplay/android-developer/answer/11926878)).
- **Play Billing.** New apps and updates that sell anything must use Play
  Billing Library 8 or newer
  ([deprecation schedule](https://developer.android.com/google/play/billing/play-developer-apis-deprecations)).
  Momentum Pro uses `in_app_purchase` 3.3, which is built on Billing
  Library 9.
- **Ads.** An app with ads must say so in Play Console (App content > Ads)
  and declare the advertising ID. In the EEA, UK and Switzerland a
  Google-certified consent form must be shown first; the app does this with
  Google's UMP form, which you set up in AdMob (Privacy & messaging).
- **Subscriptions.** The purchase screen must show the price and that it
  renews until cancelled, and offer a way to restore; the Momentum Pro screen
  does.
- **AI-generated content.** An app in which chatting with an AI is a central
  feature must let people report an offensive reply to the developer without
  leaving the app, and the developer is expected to use the reports
  ([policy](https://support.google.com/googleplay/android-developer/answer/13985936)).
  The coach is one of four tabs and the main reason to buy Momentum Pro, so
  treat it as covered. Every reply a model wrote has a Report button; the
  report (that reply and a reason, never what the person typed) goes to the
  coach server, and you read reports in its log
  ([how](../server/README.md#reports-of-coach-replies)). The button needs the
  coach server: see "Do not ship".
- **Closed testing (you).** Personal developer accounts created after
  13 November 2023 must run a closed test with at least 12 testers for 14 days
  before they can apply for production. This is the longest step, so start it
  early.

## Before the first upload

1. **Play Console account (you).** Sign in at play.google.com/console, pay the
   one-time USD 25 fee and complete identity verification. You must be 18 or
   older. The fee is paid by credit or debit card (prepaid cards are not
   accepted), and Google may ask for a government ID in the same legal name
   as the card. Google verifies your email addresses and phone number with
   one-time codes and links the account to a Google payments profile in your
   real name. A personal account also has to confirm a real Android phone
   (Android 10 or later, not rooted) with the Play Console mobile app before
   it can publish
   ([Google's page](https://support.google.com/googleplay/android-developer/answer/14316361)).
   **What becomes public:** for a personal account Google shows your legal
   name, your country and the developer email address on Google Play, and
   your full address as soon as the account sells anything, which Momentum
   Pro does
   ([Google's page](https://support.google.com/googleplay/android-developer/answer/13628312)).
   The address is the one in the payments profile. Decide before you create
   the subscription whether you accept that.
2. **Upload key (you).** Create it once, on your own computer, and keep it
   and its password out of the repo. `keytool` comes with Android Studio and
   with any Java development kit. It asks for a password and a few details
   about you.

   Linux or macOS:

   ```bash
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks > upload-keystore.b64   # macOS: base64 -i upload-keystore.jks
   ```

   Windows, in PowerShell. If `keytool` is not found, run
   `winget install EclipseAdoptium.Temurin.21.JDK` first and open a new
   window:

   ```powershell
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\upload-keystore.jks")) | Set-Clipboard
   ```

   The second line puts the encoded key on the clipboard, ready to paste.

   In GitHub, open **Settings → Secrets and variables → Actions** and add:
   `ANDROID_KEYSTORE_BASE64` (the contents of the `.b64` file, or what is on
   the clipboard), `ANDROID_KEYSTORE_PASSWORD` (the password you gave
   keytool) and `ANDROID_KEY_ALIAS` (`upload`). `ANDROID_KEY_PASSWORD` is
   only for a key with a password of its own; keytool gives a new key the
   keystore's password, so leave it out. The next CI run attaches a signed
   `.aab`, or names the secret that is wrong. Turn on Play App Signing when
   you upload it. Back the keystore up somewhere safe: if it's lost, you have
   to go through Google's upload-key reset.
3. **App id.** `app.momentumcoach` becomes permanent with the first upload.
   **A new number for every upload:** Play refuses a build whose version
   code it has already received. Before each further upload, raise the number
   after the `+` in `version:` in `pubspec.yaml` (`1.0.0+1`, then `1.0.0+2`,
   and so on).
4. **Privacy policy URL.** `https://sachin1024-92.github.io/momentum/privacy.html`
   once the website is live (see "Website hosting" below). The app's own
   links to the privacy policy and the terms (Settings and the Momentum Pro
   screen) open the same address, so they do nothing useful until it is.
   First replace the placeholder support email marked `TODO(owner)` in
   `tools/site/build_site.py`, set the effective date there to the day the
   site goes live, and regenerate (`tools/site/README.md`).
5. **Store listing.** Title, short and full description (English and Hindi),
   a 512×512 icon, a 1024×500 feature graphic and at least 2 phone
   screenshots. The text is ready in [`docs/store-listing/`](store-listing)
   and the icon is `website/icon-512.png`. The feature graphic is
   `docs/store-listing/feature-graphic.png`, and eight phone screenshots
   (1080×2160, four English and four Hindi) are in
   `docs/store-listing/screenshots/`. The screenshots are drawn by the app's
   own code in a browser with sample habits
   (`tools/store/make_screenshots.sh`), so they show no ad banner and the
   coach in offline mode. Retake them on a phone if you want the listing to
   show the live coach or the banner.
6. **Console forms (you).** Data safety (answers below), content rating,
   target audience (13+; do not tick "children"), ads declaration (**Yes,
   contains ads** once an ad unit is configured), advertising ID declaration
   (**Yes**, for advertising) and, under App content, the health apps and
   generative AI questions (the coach is AI-generated encouragement, not
   medical advice; say so).

## Earning money

Nothing below is switched on until you do these steps.

**Ads (AdMob)**

1. Create an AdMob account, add the app, and create one **Banner** ad unit.
2. In GitHub (Settings > Secrets and variables > Actions > **Variables**) add
   `ADMOB_APP_ID` (looks like `ca-app-pub-…~…`) and `ADMOB_BANNER_ID`
   (`ca-app-pub-…/…`). CI passes them to the build. Locally:
   `ADMOB_APP_ID=… flutter build appbundle --release --dart-define=ADMOB_BANNER_ID=…`.
3. In AdMob > Privacy & messaging, create the European regulations message
   (and US states if you want). The app shows it automatically.
4. Put your `app-ads.txt` line (AdMob shows it) in `website/app-ads.txt` and
   publish the site at the developer website you list in Play Console.
5. Never tap your own live ads. Test with a debug build, which always uses
   Google's test banner.

**Momentum Pro (subscription)**

1. In Play Console, set up a payments profile (Setup > Payments profile).
2. Monetize > Products > Subscriptions > create a subscription with the
   product ID **`momentum_pro`**. Add a monthly and a yearly base plan with
   your prices, and activate them. Do not add a free trial or an
   introductory price yet: the app sells plain plans only and leaves out any
   offer that has one, because it cannot yet word the trial terms the way
   Google's subscription policy requires.
3. Add yourself under Setup > License testing to buy without being charged.
4. Upload a build to internal testing; purchases only work in a build
   installed from Play.

**Live coach (cost, not income)**

Deploy `server/` (see `server/README.md`) and add the repository variable
`COACH_API_URL`. Each live reply costs a fraction of a cent of xAI usage;
free users get 5 a day, and the server has its own caps, which Pro
subscribers share: by default 10 replies a minute and 100 a day per network
address, and 2000 a day in total (`RATE_LIMIT_PER_MINUTE`,
`DAILY_LIMIT_PER_CLIENT`, `DAILY_LIMIT_TOTAL`). People on the same mobile
carrier can share one address, so raise the per-address cap as the app grows.
The server cannot yet tell a subscriber from a free user; giving subscribers
their own allowance needs the server-side purchase check listed under "Still
missing". This is why the app and the listing say "without the free daily
limit (fair use applies)" and not "unlimited".

## Data safety answers (from the current code)

Answer for the build you upload. Ads and the live coach only apply when the
build was given `ADMOB_BANNER_ID` / `COACH_API_URL`.

- **Stays on the phone, not collected:** habits and streaks, reminder times,
  language and theme, the focus timer, widget content, the count of free
  live replies used today, and whether Pro is active.
- **On-device AI coach:** processed on the phone by Google's on-device model.
  Not collected or shared.
- **Live coach chat (collected; xAI keeps it for 30 days):** messages are
  sent to the Momentum coach server, which forwards them to xAI to write a
  reply. The server doesn't store message contents; Cloud Run's request logs
  keep the client IP and user agent (30 days by default), and the server
  keeps IPs in memory only for rate limiting. xAI stores API requests and
  replies for 30 days by default to check for misuse, and doesn't train on
  them without your permission
  ([xAI's page](https://docs.grok.com/docs/resources/faq-api/security), read
  December 2026).
- **Ads (shared with Google AdMob):** "Device or other IDs" (advertising ID)
  and approximate location derived from IP, plus app interactions and
  diagnostics that the ads SDK gathers. Purpose: advertising, analytics,
  fraud prevention. Use
  [Google's AdMob data disclosure guide](https://developers.google.com/admob/android/privacy/play-data-disclosure)
  for the exact boxes.
- **Reported coach replies (collected, kept up to 30 days):** when someone
  taps Report under an AI reply, that reply, the reason they chose, which
  model wrote it and the app's language go to the coach server's log. What
  they typed is not sent.
- **What to enter for those two.** One data type, "Messages > Other in-app
  messages" (Google's own example for it is chat content), answered with
  [Google's definitions](https://support.google.com/googleplay/android-developer/answer/10787469):
  - Collected: yes.
  - Shared: no. Google doesn't count handing data to a service provider,
    "an entity that processes user data on behalf of the developer and based
    on the developer's instructions", as sharing. xAI is that for as long as
    you never allow it to train on your API data; if you do, the answer
    becomes yes.
  - Processed ephemerally: no. That answer is only for data that is held in
    memory just long enough to serve the request, and both xAI and the report
    log keep it for 30 days.
  - Required or optional: optional. People choose to chat with the live coach
    and to report a reply, and the rest of the app works without either.
  - Purposes: "App functionality", and "Fraud prevention, security, and
    compliance" (xAI's misuse check, and the reports Google Play asks for).
  - Encrypted in transit: yes.
- **Purchases:** handled by Google Play. Declare "Purchase history":
  collected by Google Play Billing for app functionality; the app itself only
  learns whether the subscription is active.
- **Permissions in the release build:** `INTERNET` and
  `ACCESS_NETWORK_STATE`; `POST_NOTIFICATIONS` (asked when a reminder is
  switched on or a focus session is first started);
  `POST_PROMOTED_NOTIFICATIONS` (Android 16 Live Update for the timer, no
  prompt); `RECEIVE_BOOT_COMPLETED` (restore reminders after a restart);
  `VIBRATE` and `WAKE_LOCK` (plugins); `FOREGROUND_SERVICE` (added by the
  background-work library that the ads and widget libraries bring in; the app
  itself starts no foreground service and declares no service type);
  `com.google.android.apps.aicore.service.BIND_SERVICE` (talk to the phone's
  on-device AI); `com.android.vending.BILLING`;
  `com.google.android.gms.permission.AD_ID` and the `ACCESS_ADSERVICES_*`
  permissions (ads SDK). No location, contacts, camera, microphone or storage
  permission, and no exact-alarm permission. This list was read from the
  built APK with `aapt2 dump badging`; run it again after changing plugins.
- No account and no analytics SDK of our own.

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

- **A run on a real phone.** Everything is covered by automated tests with
  stand-ins for Google's services, and the release build compiles, but
  purchases, ads, the consent form, the on-device model, the Live Update
  and the widget have not been exercised on a device. Do this in internal
  testing before the closed test.
- **Server-side purchase checks** for Momentum Pro (see README, Monetization).
- **An on-time "session complete" alert on a sleeping phone, Android 12 and
  later.** There the alert comes from an inexact alarm, which Android may
  deliver late (within an hour, by its documentation). The focus timer
  already sets an exact alarm wherever the system allows one, so the only
  change needed is to declare the permission in `AndroidManifest.xml`:
  `USE_EXACT_ALARM`, with `SCHEDULE_EXACT_ALARM` limited by
  `android:maxSdkVersion="32"` for Android 12. Google Play only accepts
  `USE_EXACT_ALARM` from apps whose core function is an alarm, a timer or a
  calendar, and asks for a declaration in Play Console, so check its current
  policy and decide whether Momentum qualifies before adding it.
- **Free trials and introductory prices.** Not shown by the app; see
  "Earning money".
- **Screenshots from a phone** (optional). The ones in
  `docs/store-listing/screenshots/` come from a browser; see step 5.
- **A public support email** in the website's privacy policy and terms.

## Do not ship

- An xAI or other AI-provider key inside the app. The app only knows the coach
  server's URL. The key lives on the server (see `server/README.md`).
- A build without `COACH_API_URL` under the current store listing. Most
  phones would then get only the built-in notes where the listing promises
  an AI coach, and a phone with Gemini Nano would get AI replies with no
  Report button, because reports go to the coach server. Deploy the server
  first, or take the AI coach out of the listing and out of Momentum Pro for
  that release.
- A release built without `key.properties`. It's signed with the debug key,
  and Play rejects it.
