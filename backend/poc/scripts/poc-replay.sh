#!/usr/bin/env bash
# POC 2 — Request replay (MVP_SPEC.md Phase 0).
# Verifies a media URL downloads when given the same referer/UA/cookie a WebView would have.
# Usage:
#   MEDIA_URL=... SOURCE_PAGE=... USER_AGENT=... [COOKIE=...] ./poc-replay.sh
set -euo pipefail

: "${MEDIA_URL:?Set MEDIA_URL to the real media URL}"
: "${SOURCE_PAGE:?Set SOURCE_PAGE to the page referer}"
UA="${USER_AGENT:-Mozilla/5.0}"
OUT="${OUT:-poc-replay-test.mp4}"

ARGS=(-fSL --max-time 60 -H "Referer: ${SOURCE_PAGE}" -H "User-Agent: ${UA}")
if [ -n "${COOKIE:-}" ]; then
  ARGS+=(-H "Cookie: ${COOKIE}")
fi

echo "Downloading media with replay headers (referer/UA${COOKIE:+/cookie})..."
curl "${ARGS[@]}" --output "$OUT" "$MEDIA_URL"
echo "Saved to $OUT"
echo "Open the file in a player to confirm it plays."
echo "Per POC 2: missing headers should fail 401/403; correct headers should pass."
