#!/usr/bin/env bash
# Runs the Quicky Quickshell greeter in the foreground and immediately quits MangoWM
# once Quickshell exits after Greetd.launch(), so greetd starts the user's session cleanly.

set -u

qs_log="${XDG_RUNTIME_DIR:-/tmp}/quicky-greeter-qs.log"
qs -p /usr/share/quicky-greeter >"$qs_log" 2>&1 || true

# Terminate THIS greeter MangoWM compositor cleanly so greetd hands off to the user session.
mmsg dispatch quit >/dev/null 2>&1 || mmsg -d quit >/dev/null 2>&1 || true
if [[ -n "${QUICKY_GREETER_MANGO_PID:-}" ]]; then
  for _ in 1 2 3 4 5 6; do
    kill -0 "$QUICKY_GREETER_MANGO_PID" 2>/dev/null || exit 0
    sleep 0.05
  done
  kill -TERM "$QUICKY_GREETER_MANGO_PID" 2>/dev/null || true
else
  sleep 0.1
  pkill -u "$(id -u)" -x mango >/dev/null 2>&1 || true
fi
