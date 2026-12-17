# Momentum

Momentum is an Android app, written in Flutter, for small daily wins: a quote
to start the day, habits with honest streaks, a 25-minute focus timer and a
friendly AI coach. It works offline, needs no account, and keeps your habits
and settings on your phone.

- App id: `app.momentumcoach`
- Website: <https://sachin1024-92.github.io/momentum/> (built from [`website/`](website))
- Store listing: <https://play.google.com/store/apps/details?id=app.momentumcoach> (not published yet)

## Features

- **English and Hindi.** Every screen, notification and built-in coach reply
  is translated. The app follows the phone's language, or the choice made in
  Settings.
- **Daily quote.** One quote per calendar day on the Home screen, the same one
  the morning reminder and the home screen widget show. The 85 quotes are the
  ones on the website: each named author comes with the work quoted, and the
  rest are Momentum's own lines. Share a quote as a picture card with a link
  to the app.
- **Habits and streaks.** Tick habits off each day. A streak counts calendar
  days: miss a day and it starts again; untick by mistake and it goes back.
  Home shows real numbers: best streak, habits done today, focus sessions
  today.
- **Focus timer.** 15, 25 or 50 minutes, with pause and reset. A session is
  stored as the moment it ends, so it survives leaving or restarting the app.
  While it runs, an ongoing notification counts down; on Android 16 it asks
  to be a Live Update (lock screen and status bar chip). When the time is up
  a second notification says so: at once if the app is awake, otherwise from
  an alarm, which Android 12 and later may deliver late on a sleeping phone
  (see "Still missing" in `docs/PLAY_STORE.md`).
- **AI coach.** A short chat about motivation, habits and focus, answered by
  whichever of these is available, and labelled as such:
  - *On-device AI*: Gemini Nano through ML Kit's Prompt API, on phones that
    have it. Messages never leave the phone and replies cost nothing to serve.
  - *Live coach*: the coach server in [`server/`](server), which holds the AI
    provider's API key (never in the app). Free users get 5 live replies a
    day; Momentum Pro removes the limit.
  - *Offline*: built-in replies.

  A message that suggests the person may be in danger never reaches a model:
  the app shows a fixed message with emergency and helpline numbers.

  Every reply a model wrote has a **Report** button under it, which Google
  Play requires of an app that writes with AI. Reporting sends that one
  reply, and nothing the person typed, to the coach server, where the
  developer reads it (see [`server/README.md`](server/README.md#reports-of-coach-replies)).
  A build without a coach server has no button, because there is nowhere to
  send a report.
- **Momentum Pro.** A Google Play subscription (product ID `momentum_pro`):
  no ads and the live coach without the free daily limit (the server's
  fair-use caps still apply), with restore and a link to manage
  the subscription.
- **Ads.** An AdMob banner on Home and Habits for people without Pro, shown
  only after Google's consent form where the law requires one. No ad unit is
  configured by default, so a plain build shows no ads.
- **Home screen widget.** Habits done today, best streak and the day's quote.
- **Reminders.** An optional daily quote notification and an evening habit
  check-in that only fires while habits are still unticked. They are scheduled
  on the phone with inexact alarms (no exact-alarm permission) and survive a
  reboot. A reminder left on show is taken down once it is out of date: a
  quote when the next day's is due, a check-in when its day is over or the
  last habit is ticked. Notification permission is asked for when a reminder
  is switched on.
- **Settings.** Language, reminder times, dark mode, Momentum Pro, the
  on-device model (where the phone has one), the widget, ad privacy choices
  (where required), and links to the privacy policy and terms.

## Screenshots

| Home | Habits | Focus | Coach |
| --- | --- | --- | --- |
| <img src="docs/store-listing/screenshots/en-1-home.png" width="180" alt="Home screen with the quote of the day and today's progress"> | <img src="docs/store-listing/screenshots/en-2-habits.png" width="180" alt="Habit list with streaks"> | <img src="docs/store-listing/screenshots/en-3-focus.png" width="180" alt="Focus timer set to 25 minutes"> | <img src="docs/store-listing/screenshots/en-4-coach.png" width="180" alt="Coach chat with a built-in reply"> |
| <img src="docs/store-listing/screenshots/hi-1-home.png" width="180" alt="Home screen in Hindi"> | <img src="docs/store-listing/screenshots/hi-2-habits.png" width="180" alt="Habit list in Hindi"> | <img src="docs/store-listing/screenshots/hi-3-focus.png" width="180" alt="Focus timer in Hindi"> | <img src="docs/store-listing/screenshots/hi-4-coach.png" width="180" alt="Coach chat in Hindi"> |

Drawn by the app's own code in a browser with sample habits
(`tools/store/make_screenshots.sh`), not captured on a phone.

## Project layout

| Path | What it is |
|---|---|
| `lib/` | The Flutter app. `config/brand.dart` holds the app name, app id and public links; `l10n/` the English and Hindi messages (`app_en.arb`, `app_hi.arb`); `data/quotes_data.dart` the generated quotes; `screens/`, `providers/` (Riverpod), `services/` (coach, purchases, ads, sharing, reminders, timer and widget bridges), `models/`, `utils/`. |
| `test/` | Unit and widget tests (`flutter test`). |
| `android/` | The Android project (Gradle Kotlin DSL), generated by Flutter 3.50.1 and customised for release signing, reminders and link opening. Kotlin in `app/src/main/kotlin/` adds the on-device model bridge, the focus timer notification and the home screen widget. |
| `server/` | The coach server: a small Dart HTTP proxy that holds the AI provider's API key, validates requests and rate-limits them. Has its own README, tests and CI. |
| `website/` | The static marketing site, privacy policy and terms, served by GitHub Pages. |
| `tools/site/` | Python scripts that generate and validate `website/`. See [tools/site/README.md](tools/site/README.md). |
| `tools/store/` | Draws the store screenshots from the app's own code (`make_screenshots.sh`). |
| `docs/` | Google Play checklist ([docs/PLAY_STORE.md](docs/PLAY_STORE.md)) and the store listing in English and Hindi: text, feature graphic and screenshots (`docs/store-listing/`). |
| `.github/workflows/` | CI for the app, the server, a secret scan, and the website deploy. |

## Getting started

You need Flutter **3.50.1** (stable, with Dart 3.14), JDK 21 and the Android
SDK (platform 36; Gradle downloads anything else it needs).

```sh
git clone -b momentum https://github.com/sachin1024-92/daily-motivation-ai.git momentum
cd momentum
flutter pub get
flutter analyze        # expected: No issues found!
flutter test
flutter run            # on a device or emulator
```

The Android build uses the Flutter 3.50.1 template defaults: compileSdk and
targetSdk 36 (what Google Play requires from 31 August 2026), AGP 9.3.1,
Kotlin 2.4.20 and Gradle 9.5. The one change is minSdk 26 (Android 8.0),
which the on-device model needs; Flutter's own default is 24.

### Running with the live coach

Without configuration the coach tab uses offline replies. To use the live
coach, run the server (locally or on Cloud Run, see
[server/README.md](server/README.md)) and pass its URL at build time:

```sh
# Android emulator talking to a server on your machine
flutter run --dart-define=COACH_API_URL=http://10.0.2.2:8080

# A release build against a deployed server, with the optional app token
flutter build appbundle --release \
  --dart-define=COACH_API_URL=https://momentum-coach-xxxxx.a.run.app \
  --dart-define=COACH_APP_TOKEN=the-token-you-set-as-APP_TOKEN
```

Use an `https://` URL for any build you give to other people. The app token
is compiled into the app and is not a secret; the server's rate limits and
daily ceiling are the real protection.

### Release builds

`flutter build apk --release` and `flutter build appbundle --release` sign
with `android/key.properties` when it exists and fall back to the debug key
otherwise (fine for testing, not accepted by Google Play). Creating the upload
key and wiring it into CI is described in
[docs/PLAY_STORE.md](docs/PLAY_STORE.md#signing).

## CI

| Workflow | Runs on | Does |
|---|---|---|
| `flutter-ci.yml` | pushes and PRs to `main` or `momentum` that touch the app | Flutter 3.50.1, Java 21: `flutter pub get --enforce-lockfile`, `flutter analyze` (any issue fails), `flutter test --coverage` with a floor on line coverage, a release APK artifact, and a signed App Bundle artifact when the four signing secrets are set. |
| `server-ci.yml` | pushes and PRs to `main` or `momentum` that touch `server/` | `dart pub get --enforce-lockfile`, `dart analyze`, `dart test`, and a Docker build of the server image. |
| `secret-scan.yml` | every push and PR to `main` or `momentum` | Fails if something that looks like an API key, token, private key, keystore or `.env` file is committed. |
| `pages.yml` | pushes to `main` that change `website/` | Publishes `website/` to GitHub Pages. |

Dependabot ([`.github/dependabot.yml`](.github/dependabot.yml)) opens weekly
pull requests for newer versions of the app's and the server's packages, the
Android build plugins and the Actions used above. GitHub reads that file from
the default branch only.

## Website

`website/` is plain HTML, CSS and a little JavaScript, in English and Hindi.
The pages are generated by `tools/site/build_site.py` and checked by
`tools/site/validate_site.py`; see [tools/site/README.md](tools/site/README.md)
to change and regenerate them, and [website/README.md](website/README.md) for
the launch checklist (support email, AdMob `app-ads.txt`, custom domain).

To deploy: in the repository on GitHub go to **Settings → Pages → Build and
deployment → Source** and choose **GitHub Actions**. After that every push to
`main` that changes `website/` publishes it, and you can also run **Deploy
website to GitHub Pages** by hand from the Actions tab. The site expects the
repository to be called `momentum`, which gives the address
`https://sachin1024-92.github.io/momentum/`; the privacy policy URL for the
Play Console is `https://sachin1024-92.github.io/momentum/privacy.html`.

Note: GitHub Pages won't publish from a private repository on a free plan.
While this repo is private, host `website/` from a separate public repo, the
`sachin1024-92.github.io` user site, or Netlify/Cloudflare Pages; see
[docs/PLAY_STORE.md](docs/PLAY_STORE.md#website-hosting).

## Monetization

Both parts are built. Neither earns anything until you connect your own
accounts; steps are in [docs/PLAY_STORE.md](docs/PLAY_STORE.md#earning-money).

- **Ads (free version).** An AdMob banner, hidden for Pro. Build with
  `--dart-define=ADMOB_BANNER_ID=<your banner unit>` and set `ADMOB_APP_ID`
  for Gradle. Without them a release build requests no ads; a debug build
  uses Google's test banner.
- **Momentum Pro.** A subscription with the product ID `momentum_pro`, sold
  through Google Play Billing (library 9, via `in_app_purchase`). Create the
  product and its monthly and yearly base plans in Play Console. Plain plans
  only: an offer with a free trial or an introductory price is left out of
  the plan list. A purchase that is still waiting for payment does not
  unlock Pro. The app asks Google Play what the account owns at each start
  and each return to the app; when Play does not answer, the last known
  answer stands.

Known limit: Pro is decided on the phone from what Google Play reports. There
is no server-side receipt check yet, so a modified phone could fake it. Add
one (Google Play Developer API) before Pro unlocks anything costly; today the
only cost at stake is the live coach, which the server rate-limits anyway.

Text changes: edit `lib/l10n/app_en.arb` and `app_hi.arb` (same keys in
both), then `flutter gen-l10n`. Quote changes: edit
`tools/site/content_quotes.py`, then run `tools/site/gen_app_quotes.py` and
`tools/site/build_site.py` so the app and the website stay the same.

## License

All rights reserved. This repository is private; no licence is granted to
use, copy, modify or distribute the code without written permission from the
owner.
