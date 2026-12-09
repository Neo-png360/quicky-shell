#!/usr/bin/env bash
# User session launcher invoked by greetd after Quicky Greeter authenticates a user.
# Runs as the logged-in user (after greetd sources /etc/profile and ~/.profile).
# Usage: launch-session.sh <wayland|x11> <exec-string-or-argv...>

set -u

session_type="${1:-wayland}"
shift || true

state_dir="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}"
err_file="$state_dir/last-error"
[[ -w "$err_file" || -w "$state_dir" ]] && rm -f "$err_file" 2>/dev/null || true

log_dir="${XDG_STATE_HOME:-$HOME/.local/state}/quicky-greeter"
log_file="$log_dir/session.log"
if ! mkdir -p -m 700 "$log_dir" 2>/dev/null; then
  log_file="/tmp/quicky-session-$(id -u).log"
fi

record_error() {
  local msg="$1"
  msg="${msg//$'\r'/}"
  msg="${msg//$'\n'/ }"
  msg="${msg:0:180}"
  printf '[quicky-session] ERROR: %s\n' "$msg" >>"$log_file" 2>/dev/null || true
  command -v logger >/dev/null 2>&1 && logger -t quicky-session -- "$msg" 2>/dev/null || true
  if [[ -w "$state_dir" ]]; then
    local tmp_err
    tmp_err="$(mktemp "$state_dir/.last-error.XXXXXX" 2>/dev/null || true)"
    if [[ -n "$tmp_err" ]]; then
      printf '%s\n%s\n' "$(date +%s)" "$msg" >"$tmp_err" 2>/dev/null || true
      chmod 644 "$tmp_err" 2>/dev/null || true
      mv -f "$tmp_err" "$err_file" 2>/dev/null || rm -f "$tmp_err" 2>/dev/null || true
    fi
  fi
}

# Never inherit a stale display socket (would trick Wayland compositors into nested mode).
unset WAYLAND_DISPLAY DISPLAY

if [[ -z "${XDG_RUNTIME_DIR:-}" ]]; then
  uid="$(id -u)"
  if [[ -d "/run/user/$uid" && -w "/run/user/$uid" ]]; then
    export XDG_RUNTIME_DIR="/run/user/$uid"
  fi
fi

# Wait briefly if the greeter's compositor is still releasing DRM/seat (0ms when already gone).
if command -v pgrep >/dev/null 2>&1; then
  i=0
  while (( i < 40 )) && pgrep -u greeter -x mango >/dev/null 2>&1; do
    sleep 0.05
    i=$((i + 1))
  done
  (( i > 0 )) && sleep 0.05
fi

# Parse desktop Exec= command into argv without eval.
declare -a argv=()
if (( $# == 0 )); then
  argv=(mango)
elif (( $# > 1 )); then
  argv=("$@")
else
  raw_exec="$1"
  if command -v python3 >/dev/null 2>&1; then
    mapfile -d '' -t argv < <(
      python3 - "$raw_exec" <<'PY'
import shlex, sys
try:
    parts = shlex.split(sys.argv[1])
except ValueError:
    parts = sys.argv[1].split()
for p in parts:
    sys.stdout.write(p + "\0")
PY
    )
  else
    read -r -a argv <<<"$raw_exec"
  fi
fi

# Apply any leading VAR=val assignments from custom .desktop Exec= lines.
while (( ${#argv[@]} > 1 )) && [[ "${argv[0]}" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; do
  export "${argv[0]}"
  argv=("${argv[@]:1}")
done

{
  printf '=== quicky-session %s ===\n' "$(date -Iseconds 2>/dev/null || date)"
  printf 'user=%s type=%s cmd=%s\n' "${USER:-$(id -un)}" "$session_type" "${argv[*]:-}"
  printf 'XDG_VTNR=%s XDG_SEAT=%s XDG_RUNTIME_DIR=%s XDG_SESSION_TYPE=%s XDG_CURRENT_DESKTOP=%s\n' \
    "${XDG_VTNR:-unset}" "${XDG_SEAT:-unset}" "${XDG_RUNTIME_DIR:-unset}" \
    "${XDG_SESSION_TYPE:-unset}" "${XDG_CURRENT_DESKTOP:-unset}"
} >"$log_file" 2>/dev/null || true

bin="${argv[0]:-}"
if [[ -z "$bin" ]]; then
  record_error "Empty session command"
  exit 1
fi

resolved="$(command -v -- "$bin" 2>/dev/null || true)"
if [[ -z "$resolved" ]]; then
  record_error "Session command not found: $bin"
  exit 127
fi

declare -a run_cmd=()
if [[ "$session_type" == "x11" ]]; then
  if ! command -v startx >/dev/null 2>&1; then
    record_error "startx not found (install xorg-xinit for X11 sessions)"
    exit 127
  fi
  seat="${XDG_SEAT:-seat0}"
  run_cmd=(startx "$resolved" "${argv[@]:1}" -- -seat "$seat" -keeptty)
  [[ -n "${XDG_VTNR:-}" ]] && run_cmd+=("vt${XDG_VTNR}")
else
  run_cmd=("$resolved" "${argv[@]:1}")
  # On non-systemd systems without a user D-Bus socket, start a session bus.
  if [[ ! -d /run/systemd/system && -z "${DBUS_SESSION_BUS_ADDRESS:-}" && ! -S "${XDG_RUNTIME_DIR:-/nonexistent}/bus" && "$(basename "$resolved")" != "dbus-run-session" ]] \
      && command -v dbus-run-session >/dev/null 2>&1; then
    run_cmd=(dbus-run-session -- "${run_cmd[@]}")
  fi
fi

# Run in foreground so stdin stays attached to the VT and signals behave identically to TTY launch.
start_ts="$(date +%s)"
rc=0
"${run_cmd[@]}" >>"$log_file" 2>&1 || rc=$?
elapsed=$(( $(date +%s) - start_ts ))

if (( rc != 0 && elapsed < 8 )); then
  last_line="$(
    tail -n +4 "$log_file" 2>/dev/null \
      | sed -E $'s/\x1b\\[[0-9;]*[[:alpha:]]//g' \
      | awk 'NF { line = $0 } END { print line }'
  )"
  if [[ -n "$last_line" ]]; then
    record_error "Session exited ($rc): $last_line"
  else
    record_error "Session exited immediately ($rc) — see $log_file"
  fi
elif (( rc == 0 || elapsed >= 8 )); then
  [[ -w "$err_file" || -w "$state_dir" ]] && rm -f "$err_file" 2>/dev/null || true
fi

exit "$rc"
