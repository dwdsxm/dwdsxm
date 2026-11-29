#!/usr/bin/env bash
# mc-start.sh - start the Minecraft service and wait until it is really ready.
# Portable across systemd or plain nohup (auto-detected).
SVC="${SVC:-minecraft-aevopt.service}"
PORT="${PORT:-25565}"

cd "$(dirname "$(readlink -f "$0")")" || exit 1

if systemctl list-unit-files 2>/dev/null | grep -q "^$SVC"; then
  if systemctl is-active --quiet "$SVC"; then echo "== already running =="; else
    echo "== starting (systemd) =="; sudo systemctl start "$SVC"
  fi
else
  if pgrep -x java >/dev/null 2>&1; then echo "== already running =="; else
    echo "== starting (nohup) =="
    [ -f run.log ] && mv -f run.log run.log.prev
    nohup java @user_jvm_args.txt @libraries/net/neoforged/neoforge/21.1.268/unix_args.txt nogui > run.log 2>&1 &
  fi
fi

echo -n "loading"
for i in $(seq 1 180); do
  ss -ltn 2>/dev/null | grep -q ":$PORT" && break
  sleep 1
  [ $((i % 5)) -eq 0 ] && echo -n "."
done
echo

if ss -ltn 2>/dev/null | grep -q ":$PORT"; then
  echo "== ready, port $PORT listening =="
else
  echo "== NOT ready, last log lines: =="; tail -8 run.log
fi