#!/bin/sh

set -eu

if [ "${CONFIGURATION:-}" != "Release" ]; then
  exit 0
fi

admob_app_id="${ADMOB_APP_ID_IOS:-}"
if [ -z "$admob_app_id" ]; then
  echo "error: Release builds require ADMOB_APP_ID_IOS." >&2
  exit 1
fi

case "$admob_app_id" in
  ca-app-pub-3940256099942544~*)
    echo "error: Release builds cannot use Google's test AdMob app ID." >&2
    exit 1
    ;;
  ca-app-pub-*~*)
    ;;
  *)
    echo "error: ADMOB_APP_ID_IOS is not a valid AdMob app ID." >&2
    exit 1
    ;;
esac
