#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
: "${DISPLAY:?Run this from a terminal in your Linux graphical session}"
command -v xauth >/dev/null || { echo 'Install xauth on the host first.' >&2; exit 1; }

# FamilyWild lets the cookie work even if the container has a different hostname.
export X11_AUTH_FILE="${TMPDIR:-/tmp}/zehitomo-x11-$(id -u).xauth"
umask 077
cookie=$(xauth nlist "$DISPLAY")
if [[ -z "$cookie" ]]; then
  echo "No X11 authentication cookie found for $DISPLAY." >&2
  exit 1
fi
rm -f "$X11_AUTH_FILE"
touch "$X11_AUTH_FILE"
printf '%s\n' "$cookie" | sed 's/^..../ffff/' | xauth -f "$X11_AUTH_FILE" nmerge -

docker compose -f docker-compose.yml -f docker-compose.x11.yml up --build -d
echo 'Start a login with: docker compose exec scrape python hardcoded/login_camoufox.py PROFILE_NAME'
