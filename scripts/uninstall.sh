#!/usr/bin/env bash
# Completely removes Quicky Shell (Floating Islands), its MangoWM config hooks,
# the `quicky` CLI launcher, and (if installed) Quicky Login Manager (greetd).
#
# Usage:
#   quicky uninstall [options]
#   bash scripts/uninstall.sh [options]
#
# Options:
#   --keep-config    save a backup copy of config.json before removing the shell folder
#   -y, --yes        skip confirmation prompts
#   --no-color       disable ANSI colors
#   --dir <path>     override install directory (default: ~/.config/quickshell/quicky)
#   --bin <path>     override launcher binary path
#   -h, --help       show this help

set -euo pipefail

ROOT="${UNINSTALL_ROOT:-}"
INSTALL_DIR="${INSTALL_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/quicky}"
BIN_PATH=""
KEEP_CONFIG=0
YES=0
USE_COLOR=1
SELF_CLEANUP=0
SELF_PATH="$0"

while (( $# > 0 )); do
  case "$1" in
    --dir)          INSTALL_DIR="${2:-}"; shift 2 ;;
    --bin)          BIN_PATH="${2:-}"; shift 2 ;;
    --keep-config)  KEEP_CONFIG=1; shift ;;
    -y|--yes)       YES=1; shift ;;
    --no-color)     USE_COLOR=0; shift ;;
    --self-cleanup) SELF_CLEANUP=1; shift ;;
    -h|--help)      sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)              printf 'Unknown option: %s\nRun with --help to see available options.\n' "$1" >&2; exit 2 ;;
  esac
done

cleanup_self() {
  (( SELF_CLEANUP )) && [[ -f "$SELF_PATH" ]] && rm -f "$SELF_PATH" 2>/dev/null || true
}
trap cleanup_self EXIT

# ── Styling helpers (matching install.sh) ───────────────────────
C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_CYAN=""
if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-dumb}" != "dumb" ]] && (( USE_COLOR )); then
  C_RESET=$'\033[0m' C_BOLD=$'\033[1m' C_DIM=$'\033[2m'
  C_RED=$'\033[31m' C_GREEN=$'\033[32m' C_YELLOW=$'\033[33m' C_CYAN=$'\033[36m'
fi

BOX_TL="+" BOX_TR="+" BOX_BL="+" BOX_BR="+" BOX_H="-" BOX_V="|"
SYM_OK="[ok]" SYM_WARN="[!]" SYM_ARROW=">" SYM_BULLET="-"
if [[ "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" == *UTF-8* || "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" == *utf8* ]]; then
  BOX_TL="╭" BOX_TR="╮" BOX_BL="╰" BOX_BR="╯" BOX_H="─" BOX_V="│"
  SYM_OK="✓" SYM_WARN="!" SYM_ARROW="›" SYM_BULLET="•"
fi

hr_line() {
  local n="$1" out="" i
  for (( i = 0; i < n; i++ )); do out+="$BOX_H"; done
  printf '%s' "$out"
}

box_line() {
  local bc="$1" tc="$2" text="$3" width="${4:-62}"
  local pad=$(( width - 2 - ${#text} ))
  (( pad < 0 )) && pad=0
  printf '%s%s%s %s%s%s%*s%s%s%s\n' \
    "$bc" "$BOX_V" "$C_RESET" "$tc" "$text" "$C_RESET" "$pad" "" "$bc" "$BOX_V" "$C_RESET"
}

info()    { printf '  %s%s%s %s\n' "$C_CYAN" "$SYM_ARROW" "$C_RESET" "$*"; }
ok_msg()  { printf '  %s%s%s %s\n' "$C_GREEN" "$SYM_OK" "$C_RESET" "$*"; }
warn()    { printf '  %s%s%s %s\n' "$C_YELLOW" "$SYM_WARN" "$C_RESET" "$*" >&2; }

ask_yn() {
  local prompt="$1" default="${2:-n}" reply="" hint="[y/N]"
  [[ "$default" == "y" ]] && hint="[Y/n]"
  if (( YES )); then
    [[ "$default" == "y" ]] && return 0 || return 1
  fi
  if [[ ! -t 0 ]]; then
    [[ "$default" == "y" ]] && return 0 || return 1
  fi
  while true; do
    printf '  %s%s%s %s %s%s%s ' "$C_BOLD" "$SYM_ARROW" "$C_RESET" "$prompt" "$C_DIM" "$hint" "$C_RESET"
    if ! IFS= read -r reply; then
      echo
      [[ "$default" == "y" ]] && return 0 || return 1
    fi
    reply="${reply,,}"
    reply="${reply#"${reply%%[![:space:]]*}"}"
    reply="${reply%"${reply##*[![:space:]]}"}"
    [[ -z "$reply" ]] && reply="$default"
    case "$reply" in
      y|yes) return 0 ;;
      n|no)  return 1 ;;
      *)     printf '    %sPlease answer y or n.%s\n' "$C_DIM" "$C_RESET" ;;
    esac
  done
}

run_root() {
  if [[ -n "$ROOT" ]] || (( EUID == 0 )); then
    "$@"
  else
    sudo "$@"
  fi
}

is_quicky_wrapper() {
  local f="$1"
  [[ -f "$f" && -r "$f" ]] || return 1
  grep -Eq 'exec qs -p "\$DIR"|quicky-update\.|quicky-uninstall\.' "$f" 2>/dev/null
}

is_safe_shell_dir() {
  local d="$1"
  [[ -d "$d" ]] || return 1
  local real_d real_home real_cfg real_qs
  real_d="$(readlink -f "$d" 2>/dev/null || printf '%s' "$d")"
  real_home="$(readlink -f "$HOME" 2>/dev/null || printf '%s' "$HOME")"
  real_cfg="$(readlink -f "${XDG_CONFIG_HOME:-$HOME/.config}" 2>/dev/null || printf '%s' "${XDG_CONFIG_HOME:-$HOME/.config}")"
  real_qs="$(readlink -f "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell" 2>/dev/null || printf '%s' "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell")"
  case "$real_d" in
    ""|"/"|"$real_home"|"$real_cfg"|"$real_qs") return 1 ;;
  esac
  [[ -f "$real_d/.quicky-shell-managed" ]] && return 0
  [[ -f "$real_d/shell.qml" && -f "$real_d/services/ConfigDefaults.js" ]] && return 0
  return 1
}

# ── Discover installed Quicky components ────────────────────────
mango_dir="${XDG_CONFIG_HOME:-$HOME/.config}/mango"
mango_cfg_dir="$mango_dir/cfg"
mango_main="$mango_dir/config.conf"
mango_quicky="$mango_cfg_dir/quicky-quickshell.conf"
mango_theme="$mango_cfg_dir/quicky-theme.conf"
mango_cursor="$mango_cfg_dir/quicky-cursor.conf"
user_greeter_state="${XDG_STATE_HOME:-$HOME/.local/state}/quicky-greeter"

greeter_share="${ROOT}/usr/share/quicky-greeter"
greeter_etc="${ROOT}/etc/quicky-greeter"
greeter_var="${ROOT}/var/lib/quicky-greeter"
greeter_dropin="${ROOT}/etc/systemd/system/greetd.service.d/10-quicky-plymouth.conf"
greetd_toml="${ROOT}/etc/greetd/config.toml"

has_shell=0
is_safe_shell_dir "$INSTALL_DIR" && has_shell=1

declare -a bin_targets=()
declare -A seen_bin=()
for candidate in "$BIN_PATH" "${ROOT}/usr/local/bin/quicky" "$HOME/.local/bin/quicky"; do
  [[ -n "$candidate" && -f "$candidate" ]] || continue
  real_b="$(readlink -f "$candidate" 2>/dev/null || printf '%s' "$candidate")"
  [[ -n "${seen_bin[$real_b]+x}" ]] && continue
  if is_quicky_wrapper "$candidate"; then
    seen_bin["$real_b"]=1
    bin_targets+=("$candidate")
  fi
done

has_mango=0
[[ -f "$mango_quicky" || -f "$mango_theme" || -f "$mango_cursor" ]] && has_mango=1
if [[ -f "$mango_main" ]] && grep -Eq 'quicky-(quickshell|theme|cursor)\.conf' "$mango_main" 2>/dev/null; then
  has_mango=1
fi

has_greeter=0
[[ -d "$greeter_share" || -d "$greeter_etc" || -d "$greeter_var" || -f "$greeter_dropin" ]] && has_greeter=1
if [[ -f "$greetd_toml" ]] && grep -q "Managed by quicky-shell" "$greetd_toml" 2>/dev/null; then
  has_greeter=1
fi

has_user_state=0
[[ -d "$user_greeter_state" ]] && has_user_state=1

# ── Banner & Plan ───────────────────────────────────────────────
rule="$(hr_line 62)"
echo
printf '%s%s%s%s%s\n' "$C_RED" "$BOX_TL" "$rule" "$BOX_TR" "$C_RESET"
box_line "$C_RED" "$C_BOLD" "Floating Islands (quicky-shell) — Uninstall" 62
printf '%s%s%s%s%s\n' "$C_RED" "$BOX_BL" "$rule" "$BOX_BR" "$C_RESET"
echo

if (( ! has_shell && ${#bin_targets[@]} == 0 && ! has_mango && ! has_greeter && ! has_user_state )); then
  info "Nothing to remove — quicky-shell does not appear to be installed."
  exit 0
fi

printf '  %sThe following items will be removed:%s\n' "$C_BOLD" "$C_RESET"
(( has_shell )) && printf '    %s Shell directory:       %s\n' "$SYM_BULLET" "$INSTALL_DIR"
(( KEEP_CONFIG && has_shell )) && [[ -f "$INSTALL_DIR/config.json" ]] && \
  printf '    %s Config backup:         %s/quicky-config.backup.json\n' "$SYM_BULLET" "${XDG_CONFIG_HOME:-$HOME/.config}"
for b in "${bin_targets[@]+"${bin_targets[@]}"}"; do
  printf '    %s Launcher command:      %s\n' "$SYM_BULLET" "$b"
done
(( has_mango )) && printf '    %s MangoWM hooks:         %s/quicky-*.conf & source line in config.conf\n' "$SYM_BULLET" "$mango_cfg_dir"
(( has_user_state )) && printf '    %s Session logs:          %s\n' "$SYM_BULLET" "$user_greeter_state"
(( has_greeter )) && printf '    %s Login manager (greetd): %s, %s, %s & greetd.service disabled (sudo)\n' \
  "$SYM_BULLET" "$greeter_share" "$greeter_etc" "$greeter_var"
echo
printf '  %sSystem packages installed via pacman/AUR (quickshell, grim, etc.) will NOT be removed.%s\n\n' "$C_DIM" "$C_RESET"

if (( ! YES )); then
  if ! ask_yn "Proceed with removing Quicky Shell?" "n"; then
    info "Uninstall cancelled — nothing was changed."
    exit 0
  fi
  echo
fi

# ── 1. Stop running Quicky instance ─────────────────────────────
if [[ -z "$ROOT" ]] && command -v qs >/dev/null 2>&1; then
  qs -p "$INSTALL_DIR" kill >/dev/null 2>&1 || true
  qs -c quicky kill >/dev/null 2>&1 || true
  ok_msg "Stopped running quicky instance (if any)"
fi

# ── 2. Clean MangoWM config hooks ───────────────────────────────
if (( has_mango )); then
  rm -f "$mango_quicky" "$mango_theme" "$mango_cursor"
  if [[ -f "$mango_main" ]] && grep -Eq 'quicky-(quickshell|theme|cursor)\.conf' "$mango_main" 2>/dev/null; then
    tmp_m="$(mktemp "$mango_dir/.config.XXXXXX")"
    grep -Ev '^[[:space:]]*source(_optional)?[[:space:]]*=.*quicky-(quickshell|theme|cursor)\.conf([[:space:]]|$)' "$mango_main" >"$tmp_m" || true
    mv -f "$tmp_m" "$mango_main"
  fi
  ok_msg "Removed MangoWM quicky config hooks"
  if [[ -z "$ROOT" ]] && command -v mmsg >/dev/null 2>&1 && [[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ]]; then
    mmsg dispatch reload_config >/dev/null 2>&1 || true
  fi
fi

# ── 3. Remove Quicky Login Manager (greetd) if installed ────────
if (( has_greeter )); then
  info "Removing Quicky Login Manager (greetd)..."
  if [[ -z "$ROOT" && -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
    if systemctl is-enabled --quiet greetd.service 2>/dev/null; then
      run_root systemctl disable greetd.service || warn "Could not disable greetd.service automatically."
    fi
  elif [[ -n "$ROOT" ]]; then
    rm -f "${ROOT}/etc/systemd/system/display-manager.service" \
          "${ROOT}/etc/systemd/system/multi-user.target.wants/greetd.service" \
          "${ROOT}/etc/systemd/system/graphical.target.wants/greetd.service"
  fi

  run_root rm -rf "$greeter_share" "$greeter_etc" "$greeter_var"
  if [[ -f "$greeter_dropin" ]]; then
    run_root rm -f "$greeter_dropin"
    run_root rmdir "$(dirname "$greeter_dropin")" 2>/dev/null || true
  fi

  if [[ -f "$greetd_toml" ]] && grep -q "Managed by quicky-shell" "$greetd_toml" 2>/dev/null; then
    latest_bak=""
    for bak in "${ROOT}/etc/greetd"/config.toml.bak-*; do
      [[ -f "$bak" ]] && latest_bak="$bak"
    done
    if [[ -n "$latest_bak" ]]; then
      run_root mv -f "$latest_bak" "$greetd_toml"
      ok_msg "Restored previous greetd config from $(basename "$latest_bak")"
    else
      run_root rm -f "$greetd_toml"
    fi
  fi

  if [[ -z "$ROOT" && -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
    run_root systemctl daemon-reload || true
  fi
  ok_msg "Removed Quicky Login Manager files and disabled greetd.service"

  # Offer to re-enable another installed display manager so next boot isn't a bare TTY.
  if [[ -z "$ROOT" && -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
    alt_dms=()
    for dm in sddm.service gdm.service lightdm.service ly.service ly@tty2.service lxdm.service slim.service emptty.service plasma-login-manager.service; do
      if [[ -f "/usr/lib/systemd/system/$dm" || -f "/etc/systemd/system/$dm" ]]; then
        alt_dms+=("$dm")
      fi
    done
    if (( ${#alt_dms[@]} > 0 )); then
      first_dm="${alt_dms[0]}"
      if (( ! YES )) && [[ -t 0 ]]; then
        echo
        info "Detected other installed login manager(s): ${alt_dms[*]}"
        if ask_yn "Re-enable $first_dm for your next reboot?" "y"; then
          run_root systemctl enable --force "$first_dm" && ok_msg "Re-enabled $first_dm" || warn "Could not enable $first_dm"
        fi
      else
        info "Other login manager(s) detected: ${alt_dms[*]} (re-enable with: sudo systemctl enable $first_dm)"
      fi
    else
      warn "No other display manager detected — next reboot will land on a TTY login prompt."
    fi
  fi
fi

# ── 4. Remove per-user greeter session logs ─────────────────────
if (( has_user_state )); then
  rm -rf "$user_greeter_state"
  ok_msg "Removed $user_greeter_state"
fi

# ── 5. Remove shell directory (with optional config backup) ─────
if (( has_shell )); then
  if (( KEEP_CONFIG )) && [[ -f "$INSTALL_DIR/config.json" ]]; then
    bak_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/quicky-config.backup.json"
    cp "$INSTALL_DIR/config.json" "$bak_cfg"
    ok_msg "Saved config backup to $bak_cfg"
  fi
  rm -rf "$INSTALL_DIR"
  ok_msg "Removed $INSTALL_DIR"
fi

# ── 6. Remove `quicky` CLI launcher(s) ──────────────────────────
for b in "${bin_targets[@]+"${bin_targets[@]}"}"; do
  if [[ -w "$b" || -w "$(dirname "$b")" ]]; then
    rm -f "$b"
  else
    run_root rm -f "$b"
  fi
  ok_msg "Removed launcher command: $b"
done

echo
printf '%s%s%s%s%s\n' "$C_GREEN" "$BOX_TL" "$rule" "$BOX_TR" "$C_RESET"
box_line "$C_GREEN" "$C_GREEN$C_BOLD" "$SYM_OK  Quicky Shell uninstalled cleanly." 62
printf '%s%s%s%s%s\n' "$C_GREEN" "$BOX_BL" "$rule" "$BOX_BR" "$C_RESET"
echo
