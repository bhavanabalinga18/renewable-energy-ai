#!/usr/bin/env bash
# Renewable Energy AI launcher (Linux). Reads launcher.conf next to this file.
DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
CONF="$DIR/launcher.conf"

fail() { echo; echo "ERROR: $1" >&2; if [ -t 0 ]; then read -r -p "Press Enter to close..." _; fi; exit 1; }
conf_get() { grep -E "^$1=" "$CONF" | tail -n1 | cut -d= -f2- | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'; }
open_url() {
  for c in xdg-open gio sensible-browser; do
    if command -v "$c" >/dev/null 2>&1; then [ "$c" = gio ] && "$c" open "$1" >/dev/null 2>&1 & [ "$c" != gio ] && "$c" "$1" >/dev/null 2>&1 & return 0; fi
  done
  echo "Could not find a way to open a browser. Open this address manually: $1"
}

[ -f "$CONF" ] || fail "launcher.conf not found in $DIR."
MODE="$(conf_get MODE)"; MODE="${MODE:-local}"; MODE="$(echo "$MODE" | tr '[:upper:]' '[:lower:]')"

if [ "$MODE" = "cloud" ]; then
  URL="$(conf_get CLOUD_URL)"; URL="${URL%/}"
  [ -n "$URL" ] || fail "CLOUD_URL is empty in launcher.conf. The HTTPS address must be set after the app is deployed. No deployment URL has been configured yet."
  case "$URL" in https://*) ;; *) fail "CLOUD_URL must start with https:// (found: $URL).";; esac
  case "$URL" in *localhost*|*127.0.0.1*) fail "CLOUD_URL points to this computer. Cloud mode needs the real deployed address.";; esac
  if command -v curl >/dev/null 2>&1; then
    curl -fsS -m 15 -o /dev/null "$URL/api/health" || fail "The website $URL could not be reached or its health check failed. Check your internet connection and CLOUD_URL."
  elif command -v wget >/dev/null 2>&1; then
    wget -q -T 15 -O /dev/null "$URL/api/health" || fail "The website $URL could not be reached or its health check failed."
  else
    echo "Note: neither curl nor wget found; skipping the reachability check."
  fi
  echo "Opening $URL"; [ "$(conf_get OPEN_BROWSER)" = "false" ] || open_url "$URL"; sleep 1; exit 0
elif [ "$MODE" != "local" ]; then
  fail "Invalid MODE '$MODE' in launcher.conf (use cloud or local)."
fi

# ---- local mode ----
PY=""
if [ -x "$DIR/.venv/bin/python" ]; then PY="$DIR/.venv/bin/python"
elif command -v python3 >/dev/null 2>&1; then PY="$(command -v python3)"
elif command -v python >/dev/null 2>&1; then PY="$(command -v python)"; fi
[ -n "$PY" ] || fail "Python 3.10+ was not found. Install it (e.g. sudo apt install python3 python3-venv), or use MODE=cloud once the app is deployed."
"$PY" -c 'import sys; sys.exit(0 if sys.version_info >= (3,10) else 1)' || fail "Python 3.10 or newer is required."
cd "$DIR" || fail "Cannot enter $DIR"
"$PY" "$DIR/launcher/launch.py"; rc=$?
[ $rc -eq 0 ] || fail "Startup failed (see message above and logs/backend.log)."
