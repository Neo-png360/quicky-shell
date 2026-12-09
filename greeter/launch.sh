#!/usr/bin/env bash
# Entrypoint invoked by greetd ([default_session] command) as the `greeter` user.
# Starts MangoWM with the dedicated greeter config, which runs run-qs.sh.

set -u

export QT_QPA_PLATFORM=wayland
export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
export QS_DISABLE_CRASH_HANDLER=1
export XDG_SESSION_TYPE=wayland
export QUICKY_GREETER_STATE="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}"
unset WAYLAND_DISPLAY DISPLAY

if [[ -z "${XDG_RUNTIME_DIR:-}" || ! -d "${XDG_RUNTIME_DIR:-}" ]]; then
  XDG_RUNTIME_DIR="/tmp/quicky-greeter-runtime-$(id -u)"
  mkdir -p -m 700 "$XDG_RUNTIME_DIR"
  export XDG_RUNTIME_DIR
fi

if command -v mango >/dev/null 2>&1 && [[ -r /etc/quicky-greeter/mango.conf ]]; then
  # Park compositor logs off VT1 so wlroots/libseat messages never flash on the console.
  exec >"$XDG_RUNTIME_DIR/greeter-compositor.log" 2>&1
  # Avoid driver-sensitive direct scan-out glitches on multi-monitor greeter sessions
  # and stick to each output's safe EDID mode (desktop MangoWM applies custom refresh rules).
  export WLR_SCENE_DISABLE_DIRECT_SCANOUT=1
  mango_cfg="/etc/quicky-greeter/mango.conf"
  if [[ -r "$QUICKY_GREETER_STATE/cursor.conf" && -d "$QUICKY_GREETER_STATE/icons" ]]; then
    export XCURSOR_PATH="$QUICKY_GREETER_STATE/icons:/usr/share/icons:/usr/local/share/icons"
    merged_cfg="$XDG_RUNTIME_DIR/mango.conf"
    if {
      cat /etc/quicky-greeter/mango.conf
      printf '\n'
      grep -E '^[[:space:]]*cursor_(theme|size)[[:space:]]*=' "$QUICKY_GREETER_STATE/cursor.conf" || true
    } >"$merged_cfg" 2>/dev/null; then
      mango_cfg="$merged_cfg"
    fi
  fi
  export QUICKY_GREETER_MANGO_PID="$$"
  exec mango -c "$mango_cfg"
fi

# Safety net: if mango is missing, drop to agreety (keeping TTY stdio) instead of looping.
if command -v agreety >/dev/null 2>&1; then
  exec agreety --cmd /bin/sh
fi
exit 1
