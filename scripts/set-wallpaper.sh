#!/usr/bin/env bash
# Applies a Wayland desktop wallpaper via swaybg without black-screen flicker.
# Usage: set-wallpaper.sh <image_path> [mode]

set -euo pipefail

img="${1:-}"
mode="${2:-fill}"

if [[ -z "$img" ]]; then
  echo "Usage: $0 <image_path> [mode]" >&2
  exit 2
fi

if [[ "$img" == "~/"* ]]; then
  img="$HOME/${img#\~/}"
fi

if [[ ! -f "$img" ]]; then
  echo "Wallpaper image not found: $img" >&2
  exit 1
fi

if ! command -v swaybg >/dev/null 2>&1; then
  echo "swaybg is not installed (install package 'swaybg' to apply wallpapers)" >&2
  exit 127
fi

old_pids="$(pgrep -u "$(id -u)" -x swaybg 2>/dev/null || true)"

# Launch new swaybg in a detached session so it survives when this script exits.
if command -v setsid >/dev/null 2>&1; then
  setsid -f swaybg -i "$img" -m "$mode" >/dev/null 2>&1 </dev/null
else
  nohup swaybg -i "$img" -m "$mode" >/dev/null 2>&1 </dev/null &
fi

# Give the new swaybg surface a moment to commit before retiring older instances.
sleep 0.25

if [[ -n "$old_pids" ]]; then
  for pid in $old_pids; do
    kill "$pid" 2>/dev/null || true
  done
fi
