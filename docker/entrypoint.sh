#!/bin/bash
# Virtual display for headed Chrome, then run the given command.
# VNC=1 also starts x11vnc on :5900 so you can see/log in to Chrome
# (compose publishes it on the host's 127.0.0.1 only — use an SSH tunnel).
set -euo pipefail

if [[ "${X11_HOST:-0}" != "1" ]]; then
echo "[entrypoint] starting Xvfb on :99 ..."
# /tmp survives stopping and starting the same container. A terminated Xvfb
# can leave its lock and socket behind, preventing the next start.
if [[ -e /tmp/.X99-lock ]]; then
  lock_pid=$(tr -d '[:space:]' </tmp/.X99-lock)
  if [[ "$lock_pid" =~ ^[0-9]+$ ]] && kill -0 "$lock_pid" 2>/dev/null; then
    process_name=$(ps -p "$lock_pid" -o comm= | tr -d '[:space:]')
    if [[ "$process_name" == Xvfb || "$process_name" == Xorg || "$process_name" == Xwayland ]]; then
      echo "[entrypoint] display :99 is already in use by $process_name (pid $lock_pid)" >&2
      exit 1
    fi
  fi
  echo "[entrypoint] removing stale Xvfb lock and socket"
  rm -f /tmp/.X99-lock /tmp/.X11-unix/X99
fi
Xvfb :99 -screen 0 1440x900x24 -ac +extension GLX +render -noreset \
  >/tmp/xvfb.log 2>&1 &
xvfb_pid=$!
export DISPLAY=:99
sleep 1
if ! kill -0 "$xvfb_pid" 2>/dev/null; then
  echo "[entrypoint] Xvfb failed to start:" >&2
  cat /tmp/xvfb.log >&2
  exit 1
fi
else
  echo "[entrypoint] using host X11 display ${DISPLAY:?DISPLAY is required}"
fi

if [[ "${VNC:-0}" == "1" ]]; then
  vnc_auth=(-nopw)
  if [[ -n "${VNC_PASSWORD:-}" ]]; then
    x11vnc -storepasswd "$VNC_PASSWORD" /tmp/vncpass >/dev/null 2>&1
    vnc_auth=(-rfbauth /tmp/vncpass)
  fi
  echo "[entrypoint] starting x11vnc on :5900 (display $DISPLAY) ..."
  x11vnc -display "$DISPLAY" -forever -shared -rfbport 5900 "${vnc_auth[@]}" \
    >/tmp/x11vnc.log 2>&1 &
fi

echo "[entrypoint] DISPLAY=$DISPLAY — running: $*"
exec "$@"
