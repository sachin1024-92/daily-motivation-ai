# Coach server

A small Dart server between the Momentum app and xAI's chat API.
The xAI API key lives only here, never in the APK, where anyone could extract
it and spend your credit.

The server:

- accepts a short chat from the app, checks it strictly, and adds its own
  system prompt (clients cannot send one);
- calls `https://api.x.ai/v1/chat/completions` (20 s timeout, at most 250
  visible reply tokens, temperature 0.7);
- limits requests per device per minute, per device per day, and in total per
  day, so a leaked app or a script cannot run up a large bill;
- writes one log line per request with method, path, status and latency
  (plus the upstream status code when xAI fails). The server's own log lines
  never contain message contents, client addresses or the key; see
  [Privacy](#privacy) for what the hosting platform records;
- takes reports of coach replies from the app and writes each one to the log,
  where you read them (see [Reports of coach replies](#reports-of-coach-replies)).
  This is the one case where a log line holds what a model wrote;
- on SIGTERM (a redeploy, or Cloud Run scaling down) stops taking new
  connections and answers the requests already in progress before it exits,
  waiting at most about 9 s, inside the 10 s that Cloud Run and `docker stop`
  allow.

## API

`POST /v1/coach` with `Content-Type: application/json`:

```json
{"messages": [
  {"role": "user", "content": "I keep skipping my morning run"},
  {"role": "assistant", "content": "What usually gets in the way?"},
  {"role": "user", "content": "I'm too tired"}
]}
```

| Answer | When |
| --- | --- |
| `200 {"reply": "..."}` | Success |
| `400 {"error": "..."}` | Not a JSON object; not 1 to 12 messages; a role other than `user` / `assistant`; last message not from the user; empty content; a message over 1000 characters or over 6000 in total; unknown fields |
| `401 {"error": "..."}` | `APP_TOKEN` is set and `X-App-Token` is missing or wrong |
| `413 {"error": "..."}` | Body over 16 KB (refused before it is parsed) |
| `415 {"error": "..."}` | Content type is not `application/json` |
| `429 {"error": "...", "reason": "..."}` + `Retry-After` | A rate limit was hit. `reason` is `minute` (per-client minute limit), `client_daily` (per-client daily limit) or `global_daily` (`DAILY_LIMIT_TOTAL`), so the app can say which |
| `502 {"error": "coach unavailable"}` | xAI failed, timed out or answered strangely. Its response is never passed on |

`POST /v1/report` with `Content-Type: application/json` takes a report of a
coach reply. The app sends one when a person taps **Report** under a reply
and chooses what is wrong with it:

```json
{"reply": "The reply as it was shown", "reason": "offensive",
 "engine": "live", "lang": "en"}
```

`reason` is `offensive`, `harmful`, `wrong` or `other`. `engine` says which
model wrote the reply: `live` (xAI, through this server) or `on_device` (the
phone's own model). `lang` is optional. Nothing the person typed is part of a
report, and a body with any other field is refused.

| Answer | When |
| --- | --- |
| `204` (no body) | The report was written to the log |
| `400 {"error": "..."}` | Not a JSON object; no reply, or one over 4000 characters; an unknown reason or engine; unknown fields |
| `401`, `413`, `415` | As for `/v1/coach` |
| `429 {"error": "...", "reason": "..."}` + `Retry-After` | More than 5 reports a minute or 30 a day from one client, or 1000 a day in total. These limits are separate from the chat limits and are not configurable |

`GET /healthz` answers `200 ok`.

## Run locally

Needs the Dart SDK 3.5 or newer (the `dart` bundled with Flutter 3.24 works).

```sh
cd server
dart pub get
read -rs XAI_API_KEY && export XAI_API_KEY   # paste the key; it is not echoed
dart run bin/server.dart
```

In another terminal:

```sh
curl -s localhost:8080/healthz
curl -s localhost:8080/v1/coach -H 'content-type: application/json' \
  -d '{"messages":[{"role":"user","content":"Give me a push for today"}]}'
```

Point a debug build of the app at it. On the Android emulator the host
machine is `10.0.2.2`:

```sh
flutter run --dart-define=COACH_API_URL=http://10.0.2.2:8080
```

Use an `https://` URL for any build you hand to other people.

With Docker instead:

```sh
docker build -t coach-server server
docker run --rm -p 8080:8080 -e XAI_API_KEY coach-server
```

Checks: `dart analyze && dart test` (CI runs both and builds the image, see
`.github/workflows/server-ci.yml`).

## Configuration

All settings are environment variables.

| Variable | Default | Meaning |
| --- | --- | --- |
| `XAI_API_KEY` | (required) | xAI API key. The server exits with a message if it is missing. It is never printed or logged |
| `GROK_MODEL` | `grok-4.7` | Model id. `grok-4.7` is the chat model xAI recommends at docs.x.ai/docs/models (checked November 2026) |
| `GROK_REASONING_EFFORT` | `low` | Sent as `reasoning_effort`. Current Grok models always reason and bill those tokens, and a pep talk needs little thought. `none` works only with `grok-4.3`; set `omit` to leave the field out for models that reject it |
| `PORT` | `8080` | Listening port. Cloud Run sets this itself |
| `APP_TOKEN` | (off) | If set, `POST /v1/coach` and `POST /v1/report` require the header `X-App-Token` with this value (compared in constant time). Build the app with `--dart-define=COACH_APP_TOKEN=...` |
| `RATE_LIMIT_PER_MINUTE` | `10` | Requests per client in any 60 s window |
| `DAILY_LIMIT_PER_CLIENT` | `100` | Requests per client per UTC day |
| `DAILY_LIMIT_TOTAL` | `2000` | Requests to xAI per UTC day from all clients together: the cost ceiling |
| `TRUST_PROXY` | `false` | `false`: a client is its socket address. `true`: the server sits behind one proxy (Cloud Run, Fly.io) and a client is the address that proxy appended, the last `X-Forwarded-For` entry. A number `n`: `n` proxies, use the n-th entry from the right |

A "client" is one IPv4 address or one IPv6 /64 network.

### About `APP_TOKEN`

The token is compiled into the APK, so anyone who unpacks the app can read
it. It stops casual scripts and drive-by use of a URL found in logs, nothing
more. The rate limits and the daily total are the real protection.

### About `TRUST_PROXY`

Leave it off unless the server runs behind a proxy; otherwise anyone could
send a made-up `X-Forwarded-For` header to get a fresh rate-limit bucket.
With it on, the server uses the entry the proxy appended (the right-most one),
not the left-most: a caller can put anything at the front of the header,
and Cloud Run has been observed to keep those values and append the address it
saw after them. Check that your platform appends the client address the same
way before relying on it elsewhere.

## Deploy to Google Cloud Run

You need a Google Cloud project with billing enabled and the `gcloud` CLI.
From the repository root:

```sh
PROJECT_ID=your-project-id
REGION=asia-south1            # pick a region near your users
gcloud config set project "$PROJECT_ID"
gcloud services enable run.googleapis.com cloudbuild.googleapis.com \
  artifactregistry.googleapis.com secretmanager.googleapis.com

# Store the key in Secret Manager. Paste it, press Enter, then Ctrl-D.
# It does not end up in your shell history.
gcloud secrets create xai-api-key --replication-policy=automatic --data-file=-

# Let Cloud Run's runtime service account read it (the default compute
# service account here; use your own if the service runs as another one).
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')
gcloud secrets add-iam-policy-binding xai-api-key \
  --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
  --role=roles/secretmanager.secretAccessor

# Build server/Dockerfile with Cloud Build and deploy it.
gcloud run deploy momentum-coach \
  --source server \
  --region "$REGION" \
  --allow-unauthenticated \
  --set-secrets XAI_API_KEY=xai-api-key:latest \
  --set-env-vars TRUST_PROXY=true \
  --max-instances 1 \
  --memory 256Mi \
  --timeout 30
```

`--allow-unauthenticated` is needed because the app calls the service
directly; the limits above guard it. `--max-instances 1` keeps the in-memory
limits meaningful (see below).

Get the URL and build the app against it:

```sh
gcloud run services describe momentum-coach --region "$REGION" \
  --format='value(status.url)'
flutter build appbundle --release --dart-define=COACH_API_URL=https://momentum-coach-xxxxx.a.run.app
```

To use an app token too, store it as a second secret and add it to the
deploy: `--set-secrets XAI_API_KEY=xai-api-key:latest,APP_TOKEN=coach-app-token:latest`.
To rotate the xAI key, add a new secret version
(`gcloud secrets versions add xai-api-key --data-file=-`) and deploy again.

## Costs and limits

- **The limits live in memory.** Each instance counts on its own, and a
  restart (a redeploy, or Cloud Run scaling to zero when idle) starts the
  counts again. With more than one instance every limit is effectively
  multiplied, hence `--max-instances 1`. Treat `DAILY_LIMIT_TOTAL` as a soft
  ceiling.
- **The hard ceiling is your xAI account.** Keep it on prepaid credits, or set
  a spending limit in the xAI console, so a bug or abuse cannot run up an open
  bill.
- **Rough cost per reply.** At the time of writing `grok-4.7` costs USD 2 per
  million input tokens and USD 6 per million output tokens, reasoning tokens
  included. A short exchange is around 500 input and 400 output tokens, about
  USD 0.003; a full 6000-character history is closer to USD 0.006. At the
  default `DAILY_LIMIT_TOTAL` of 2000 that is roughly USD 6 to 12 on a day
  the ceiling is reached. Lower `DAILY_LIMIT_TOTAL` to match your budget. For a
  cheaper coach, `GROK_MODEL=grok-4.3` with `GROK_REASONING_EFFORT=none` costs
  about a third as much. Check docs.x.ai for current prices.
- **Cloud Run itself** usually stays within its free tier at light traffic,
  and scales to zero when idle. Time spent waiting for xAI counts as instance
  time, so on days that reach the default ceiling expect a few US dollars a
  month on top.

## Reports of coach replies

Google Play requires an app that writes with AI to let people report a reply
without leaving the app, and expects the developer to use the reports
([AI-Generated Content policy](https://support.google.com/googleplay/android-developer/answer/13985936)).
In Momentum that is the **Report** button under each AI reply, and this
server is where the reports arrive. Each one is a line of JSON on standard
output:

```json
{"severity":"NOTICE","message":"coach reply reported: offensive","event":"coach_report","reason":"offensive","engine":"live","lang":"en","reply":"..."}
```

On Cloud Run, read them in the Google Cloud console under **Logging > Logs
Explorer** with this query, or from a terminal:

```sh
gcloud logging read 'resource.labels.service_name="momentum-coach" AND jsonPayload.event="coach_report"' \
  --limit 50 --format 'table(timestamp, jsonPayload.reason, jsonPayload.engine, jsonPayload.reply)'
```

To be told when one arrives, create a log-based alert on the same query
(**Logging > Logs Explorer > Create alert**) with your email as the
notification channel. Look at reports regularly. When a reply was wrong for a
reason you can fix, change the instructions in `lib/src/system_prompt.dart`
(live coach) or `onDeviceSystemPrompt` in the app's
`lib/services/coach_router.dart` (on-device coach).

Reports are kept for as long as the log is: 30 days by default on Google
Cloud. The app's privacy policy says "up to 30 days"; change one or the other
if you set a different retention.

## Privacy

Write the app's privacy policy (and its Google Play Data safety answers) from
all of the following, not only from what the server logs:

- **Chat messages** are sent to xAI to produce replies. The server does not
  store them or write them to its logs. xAI does store them: by default it
  keeps API requests and replies for 30 days to check for misuse, and does
  not train on them without permission
  ([its page](https://docs.grok.com/docs/resources/faq-api/security), read
  December 2026). A team admin can switch that storage off ("zero data
  retention") in the xAI console where it is offered.
- **A reply that a person reports** is written to the server's log with the
  reason they chose, the model that wrote it and the app's language, and
  stays there as long as the log does. What the person typed is not part of
  a report. The reply itself can repeat something they typed.
- **IP addresses are held in memory for rate limiting.** The server keys its
  limits on each caller's IP address (for IPv6, its /64 network). It keeps
  the address of every client seen today, with its request count, until the
  daily counts reset (at the first request after UTC midnight) or the server
  restarts. Addresses are never written to disk or to the server's logs.
- **Cloud Run logs every request itself.** Whatever the server prints,
  Cloud Run automatically writes a request log entry (log
  `run.googleapis.com/requests`) for each request. It includes the caller's IP
  address (`httpRequest.remoteIp`), user agent, path, status and latency.
  Cloud Logging keeps it in the project's `_Default` bucket, 30 days by
  default. Cloud Run has no setting to turn these logs off. To stop storing
  them, add an exclusion to the `_Default` sink:

  ```sh
  gcloud logging sinks update _Default \
    --add-exclusion='name=coach-request-logs,filter=LOG_ID("run.googleapis.com/requests") AND resource.labels.service_name="momentum-coach"'
  ```

  The server's own lines (method, path, status, latency, no addresses) are in
  `run.googleapis.com/stdout` and are kept, so basic monitoring still works.
  Other hosts (Fly.io, a load balancer in front) may keep similar logs;
  check theirs too.
