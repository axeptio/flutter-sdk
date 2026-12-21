#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-}"
ATTEMPTS="${2:-10}"
DELAY="${3:-15}"
# Own variable, not PUB_HOSTED_URL: pub reads that one, and a runner mirror would hide pub.dev
HOST="${AXEPTIO_PUB_API_URL:-https://pub.dev}"

if [ -z "$VERSION" ]; then
  echo "Usage: $0 <version> [attempts] [delay-seconds]" >&2
  exit 2
fi

URL="$HOST/api/packages/axeptio_sdk/versions/$VERSION"
for ((i = 1; i <= ATTEMPTS; i++)); do
  if curl -fsS --connect-timeout 10 --max-time 20 -o /dev/null "$URL" 2>/dev/null; then
    echo "✅ axeptio_sdk $VERSION is on pub.dev"
    exit 0
  fi
  [ "$i" -lt "$ATTEMPTS" ] && sleep "$DELAY"
done

echo "❌ axeptio_sdk $VERSION is not on pub.dev after $ATTEMPTS checks: the upload failed or was refused" >&2
echo "Read the 'Publish to pub.dev' step log for the server message." >&2
exit 1
