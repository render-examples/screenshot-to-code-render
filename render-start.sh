#!/bin/sh
set -eu

: "${PORT:=10000}"
: "${BASIC_AUTH_USER:=admin}"
if [ -z "${BASIC_AUTH_PASSWORD:-}" ]; then
  echo "BASIC_AUTH_PASSWORD must be set" >&2
  exit 1
fi

# Caddy wants a bcrypt hash, not the password itself.
BASIC_AUTH_HASH=$(caddy hash-password --plaintext "$BASIC_AUTH_PASSWORD")
export PORT BASIC_AUTH_USER BASIC_AUTH_HASH
unset BASIC_AUTH_PASSWORD

# Upstream disables the client-supplied OpenAI base URL only when IS_PROD is
# set. Without it, anyone signed in could send the service's OpenAI key to a
# server of their choosing.
export IS_PROD=true

mkdir -p "${SCREENSHOT_TO_CODE_DATA_DIR:-/data}" "${LOCAL_ASSET_DIR:-/data/local_assets}"

cd /app/backend
uvicorn main:app --host 127.0.0.1 --port 7001 &
backend=$!
caddy run --config /app/Caddyfile --adapter caddyfile &
proxy=$!

# Stop the container if either process exits, so Render restarts it.
trap 'kill $backend $proxy 2>/dev/null' TERM INT
while kill -0 $backend 2>/dev/null && kill -0 $proxy 2>/dev/null; do
  sleep 2
done
kill $backend $proxy 2>/dev/null || true
exit 1
