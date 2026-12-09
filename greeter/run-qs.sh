#!/usr/bin/env bash
# Runs the Quicky Quickshell greeter in the foreground and immediately quits MangoWM
# once Quickshell exits after Greetd.launch(), so greetd starts the user's session cleanly.

set -u

qs_log="${XDG_RUNTIME_DIR:-/tmp}/quicky-greeter-qs.log"
qs -p /usr/share/quicky-greeter >"$qs_log" 2>&1 || true

# Terminate THIS greeter MangoWM compositor cleanly right away (MangoWM traps SIGTERM -> quit()).
if [[ -n "${QUICKY_GREETER_MANGO_PID:-}" ]]; then
  kill -TERM "$QUICKY_GREETER_MANGO_PID" 2>/dev/null || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    kill -0 "$QUICKY_GREETER_MANGO_PID" 2>/dev/null || exit 0
    sleep 0.02
  done
  mmsg dispatch quit >/dev/null 2>&1 || mmsg -d quit >/dev/null 2>&1 || true
else
  mmsg dispatch quit >/dev/null 2>&1 || mmsg -d quit >/dev/null 2>&1 || true
  sleep 0.1
  pkill -u "$(id -u)" -x mango >/dev/null 2>&1 || true
fi
