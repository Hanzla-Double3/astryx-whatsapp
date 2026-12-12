#!/bin/sh
# astryx-whatsapp: `wacli sync` and the adapter, side by side. A fresh webhook secret every start, in memory only: the
# hook listens on this container's own loopback, so nothing outside can reach it either way.
set -eu
mkdir -p /data/home /data/store /data/state /data/config /data/cache
if [ "${1:-}" = "auth" ]; then exec wacli auth; fi            # the QR, once: docker run -it … auth
if ! wacli auth status >/dev/null 2>&1; then
  echo "whatsapp: not linked yet: scan the QR first (the plugin's login: qr)" >&2
  exit 3
fi
HOOK_PORT="${HOOK_PORT:-8477}"
HOOK_SECRET="$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"
export HOOK_PORT HOOK_SECRET
wacli sync --follow --download-media --webhook "http://127.0.0.1:$HOOK_PORT/hook" \
  --webhook-secret "$HOOK_SECRET" --webhook-allow-private &
SYNC=$!
cd /app/adapter
/app/venv/bin/python server.py &
ADAPTER=$!
# either one ending ends the container; its restart policy brings both back together
while kill -0 "$SYNC" 2>/dev/null && kill -0 "$ADAPTER" 2>/dev/null; do sleep 5; done
kill "$SYNC" "$ADAPTER" 2>/dev/null || true
exit 1
