#!/usr/bin/env bash
# Entrypoint invoked by greetd ([default_session] command) as the `greeter` user.
# Starts MangoWM with the dedicated greeter config, which runs run-qs.sh.

set -u

export QT_QPA_PLATFORM=wayland
export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
export QS_DISABLE_CRASH_HANDLER=1
export XDG_SESSION_TYPE=wayland
export QUICKY_GREETER_STATE="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}"

if [[ -z "${XDG_RUNTIME_DIR:-}" || ! -d "${XDG_RUNTIME_DIR:-}" ]]; then
  XDG_RUNTIME_DIR="/tmp/quicky-greeter-runtime-$(id -u)"
  mkdir -p -m 700 "$XDG_RUNTIME_DIR"
  export XDG_RUNTIME_DIR
fi

if command -v mango >/dev/null 2>&1 && [[ -r /etc/quicky-greeter/mango.conf ]]; then
  exec mango -c /etc/quicky-greeter/mango.conf
fi

# Safety net: if mango is missing, drop to agreety instead of looping on a black screen.
if command -v agreety >/dev/null 2>&1; then
  exec agreety --cmd /bin/sh
fi
exit 1
