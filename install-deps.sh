#!/usr/bin/env bash
# Floating Islands (Quickshell bar for MangoWM) — dependency installer for Arch-based systems.
#
# Every external program the bar uses is listed in DEPS below.
# RULE: when a feature starts using a new program, add a line here (and to README "Requirements").
#
# Usage:
#   bash install-deps.sh             install missing REQUIRED packages
#   bash install-deps.sh --all       also install missing OPTIONAL packages
#   bash install-deps.sh --check     only report what is missing, install nothing
#   bash install-deps.sh --rebuild   rebuild quickshell (fixes "built against Qt x but system has Qt y")

set -euo pipefail

# kind | command to look for | package | what it is used for
# kind: req = needed for the bar to work, opt = feature is hidden/inert without it
# command "-" = check the package itself instead of a command
DEPS=(
  "req|qs|quickshell|the shell runtime (>= 0.3.0)"
  "req|-|qt6-declarative|QML engine"
  "req|-|qt6-svg|SVG icons"
  "req|-|xkeyboard-config|keyboard layouts (us, ro, ru …; enable them in mango's xkb_rules_layout)"
  "req|mmsg|-|MangoWM IPC: tags, window title, layouts, logout (comes with mango itself)"
  "req|loginctl|systemd|lock session"
  "req|systemctl|systemd|suspend / reboot / shutdown"
  "req|wpctl|wireplumber|volume + mic control on PipeWire"
  "opt|pactl|libpulse|volume + mic control on PulseAudio (alternative to wpctl)"
  "req|nmcli|networkmanager|Wi-Fi menu + ethernet icon"
  "opt|powerprofilesctl|power-profiles-daemon|laptop power profiles (power menu)"
  "opt|nvidia-smi|nvidia-utils|GPU usage badge (NVIDIA)"
  "opt|brightnessctl|brightnessctl|screen brightness badge/menu"
  "opt|upower|upower|laptop battery badge (UPower daemon over DBus)"
  "opt|alacritty|alacritty|default terminal for Terminal=true apps in the launcher (change the `terminal` setting to use another)"
  "opt|notify-send|libnotify|\"Send a test notification\" button (Settings → Notify)"
  "opt|-|bluez|Bluetooth badge/menu (BlueZ daemon over DBus; needs bluetooth.service)"
  "opt|-|noto-fonts|default font (Noto Sans)"
  "opt|fc-list|fontconfig|font list in Settings → Size (hides bitmap and non-Latin fonts)"
)

MODE="install"
WITH_OPT=0
for arg in "$@"; do
  case "$arg" in
    --check) MODE="check" ;;
    --all) WITH_OPT=1 ;;
    --rebuild) MODE="rebuild" ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if ! command -v pacman >/dev/null 2>&1; then
  echo "This script supports Arch-based systems (pacman) only." >&2
  echo "Install the packages listed in DEPS manually." >&2
  exit 1
fi

# AUR helper if present (quickshell may come from the AUR), else plain pacman.
if command -v paru >/dev/null 2>&1; then
  PM=(paru -S --needed)
elif command -v yay >/dev/null 2>&1; then
  PM=(yay -S --needed)
else
  PM=(sudo pacman -S --needed)
fi

if [[ "$MODE" == "rebuild" ]]; then
  if command -v paru >/dev/null 2>&1; then
    paru -S --rebuild quickshell
  elif command -v yay >/dev/null 2>&1; then
    yay -S --rebuild quickshell
  else
    echo "Need paru or yay to rebuild quickshell." >&2
    exit 1
  fi
  exit 0
fi

have_pkg() { pacman -Qq "$1" >/dev/null 2>&1; }

missing_req=()
missing_opt=()
manual=()

printf '%-4s %-18s %-24s %s\n' "" "COMMAND" "PACKAGE" "USED FOR"
for entry in "${DEPS[@]}"; do
  IFS='|' read -r kind cmd pkg desc <<<"$entry"
  ok=0
  if [[ "$cmd" == "-" ]]; then
    have_pkg "$pkg" && ok=1
  else
    command -v "$cmd" >/dev/null 2>&1 && ok=1
  fi

  if (( ok )); then
    mark="ok"
  elif [[ "$pkg" == "-" ]]; then
    mark="!!"; manual+=("$cmd ($desc)")
  elif [[ "$kind" == "req" ]]; then
    mark="!!"; missing_req+=("$pkg")
  else
    mark="--"; missing_opt+=("$pkg")
  fi
  printf '%-4s %-18s %-24s %s%s\n' "$mark" "$cmd" "$pkg" "$desc" "$([[ $kind == opt ]] && echo ' [optional]')"
done
echo

# de-duplicate (systemd is listed twice)
dedup() { printf '%s\n' "$@" | awk 'NF && !seen[$0]++'; }
mapfile -t missing_req < <(dedup "${missing_req[@]+"${missing_req[@]}"}")
mapfile -t missing_opt < <(dedup "${missing_opt[@]+"${missing_opt[@]}"}")

for m in "${manual[@]+"${manual[@]}"}"; do
  echo "Install manually: $m"
done

to_install=("${missing_req[@]+"${missing_req[@]}"}")
if (( WITH_OPT )); then
  to_install+=("${missing_opt[@]+"${missing_opt[@]}"}")
elif (( ${#missing_opt[@]} )); then
  echo "Optional, not installed: ${missing_opt[*]}  (run with --all to install them)"
fi

if (( ${#to_install[@]} == 0 )); then
  echo "Nothing to install."
elif [[ "$MODE" == "check" ]]; then
  echo "Would install: ${to_install[*]}"
else
  echo "Installing: ${to_install[*]}"
  "${PM[@]}" "${to_install[@]}"
fi

# Services the bar needs running.
if [[ "$MODE" == "install" ]] && command -v powerprofilesctl >/dev/null 2>&1 \
   && ! systemctl is-enabled --quiet power-profiles-daemon 2>/dev/null; then
  read -r -p "Enable and start power-profiles-daemon now? [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] && sudo systemctl enable --now power-profiles-daemon
fi
if [[ "$MODE" == "install" ]] && have_pkg bluez \
   && ! systemctl is-enabled --quiet bluetooth 2>/dev/null; then
  read -r -p "Enable and start bluetooth.service now? [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] && sudo systemctl enable --now bluetooth
fi
if [[ "$MODE" == "install" ]] && command -v nmcli >/dev/null 2>&1 \
   && ! systemctl is-active --quiet NetworkManager 2>/dev/null; then
  echo "Note: NetworkManager is installed but not running (sudo systemctl enable --now NetworkManager)."
fi
