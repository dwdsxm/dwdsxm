#!/usr/bin/env bash
# mc-stop.sh - stop the server gracefully (saves the world).
SVC="${SVC:-minecraft-aevopt.service}"

if systemctl list-unit-files 2>/dev/null | grep -q "^$SVC"; then
  if ! systemctl is-active --quiet "$SVC"; then echo "server not running"; exit 0; fi
  echo "== stopping (systemd, saving world) =="
  sudo systemctl stop "$SVC"
else
  if ! pgrep -x java >/dev/null 2>&1; then echo "server not running"; exit 0; fi
  echo "== sending /stop via RCON =="
  python3 "$(dirname "$0")/rcon.py" 127.0.0.1 "${RCON_PORT:-25575}" "${RCON_PASS:-change-me}" stop || true
  for i in $(seq 1 30); do pgrep -x java >/dev/null 2>&1 || break; sleep 1; done
  pgrep -x java >/dev/null 2>&1 && pkill -TERM -x java
fi

if systemctl list-unit-files 2>/dev/null | grep -q "^$SVC"; then
  systemctl is-active --quiet "$SVC" && echo "still running" || echo "== stopped =="
else
  pgrep -x java >/dev/null 2>&1 && echo "still running" || echo "== stopped =="
fi