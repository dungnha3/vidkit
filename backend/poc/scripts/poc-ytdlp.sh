#!/usr/bin/env bash
# POC 1 — yt-dlp local (MVP_SPEC.md Phase 0).
# Usage: ./poc-ytdlp.sh "<url>" [--cookies-from-browser chrome]
# Developer must supply a REAL url. This only runs the probe; it does not judge pass/fail.
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <url> [extra yt-dlp args...]" >&2
  exit 1
fi

URL="$1"
shift || true

YTDLP_BIN="${YTDLP_PATH:-yt-dlp}"

echo "Probing with yt-dlp --dump-json (timeout 30s)"
START=$(date +%s)
# --no-playlist keeps it to a single item; never pass a shell-built command.
timeout 30 "$YTDLP_BIN" --dump-json --no-warnings --no-playlist "$@" "$URL" \
  | { command -v jq >/dev/null 2>&1 \
        && jq '{title, duration, format_count: (.formats | length)}' \
        || cat; }
END=$(date +%s)
echo "extract_time: $((END - START))s"
echo "Reminder: fill backend/poc/README.md with the result (pass/fail)."
