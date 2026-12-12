#!/usr/bin/env bash
# Draws the Play Store screenshots (English and Hindi) with the app's own code.
#
# The app is built for the web in a throwaway copy, opened in a headless
# browser at phone size with a few sample habits, and photographed.
#
# Needs: Flutter, Python 3, curl, and Node.js with the "playwright" package
# and its Chromium (npm install -g playwright && npx playwright install chromium).
#
#   tools/store/make_screenshots.sh
#
# Output: docs/store-listing/screenshots/<en|hi>-<1-home|2-habits|3-focus|4-coach>.png
#
# The pictures come from a browser, not a phone: they show no ad banner, no
# status bar, and the coach in its offline mode.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/docs/store-listing/screenshots"
port="${PORT:-8765}"
work="$(mktemp -d)"
server=""
cleanup() {
  if [ -n "$server" ]; then kill "$server" 2>/dev/null || true; fi
  rm -rf "$work"
}
trap cleanup EXIT

# Only what the web build needs, so nothing is added to the repository.
cp -r "$root/lib" "$root/pubspec.yaml" "$root/pubspec.lock" "$root/l10n.yaml" "$work/"
(
  cd "$work"
  flutter create --platforms=web --project-name momentum . >/dev/null
  flutter build web --release
)

python3 -m http.server "$port" --bind 127.0.0.1 --directory "$work/build/web" >/dev/null 2>&1 &
server=$!
curl -fs --retry 20 --retry-connrefused --retry-delay 1 -o /dev/null "http://127.0.0.1:$port/"

mkdir -p "$out"
node "$root/tools/store/screenshots.js" "http://127.0.0.1:$port/" "$out"
