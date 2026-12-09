#!/usr/bin/env bash
# Syncs Quicky's active visual theme, wallpaper, and login monitor into
# /var/lib/quicky-greeter/ (readable by `greeter`).
# Silently exits 0 when the greeter state directory is not installed or not writable.
# Usage: sync-greeter-theme.sh <theme_json_payload> [wallpaper_source_path]

set -euo pipefail

state_dir="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}"
payload="${1:-}"
wall_src="${2:-}"

[[ -d "$state_dir" && -w "$state_dir" ]] || exit 0
[[ -n "$payload" ]] || exit 0

wall_dst=""
if [[ -n "$wall_src" && -f "$wall_src" && -r "$wall_src" ]]; then
  wall_dst="$state_dir/wallpaper.img"
  if [[ ! -f "$wall_dst" ]] || ! cmp -s "$wall_src" "$wall_dst"; then
    tmp_w="$(mktemp "$state_dir/.wall.XXXXXX")"
    trap 'rm -f "$tmp_w"' EXIT
    cp "$wall_src" "$tmp_w"
    chmod 644 "$tmp_w"
    mv -f "$tmp_w" "$wall_dst"
    trap - EXIT
  fi
fi

# Inject resolved wallpaperPath into the JSON object if a wallpaper was synced.
tmp_j="$(mktemp "$state_dir/.theme.XXXXXX")"
trap 'rm -f "$tmp_j"' EXIT

if [[ -n "$wall_dst" ]]; then
  esc_w="${wall_dst//\\/\\\\}"
  esc_w="${esc_w//\"/\\\"}"
  trimmed="${payload%"${payload##*[![:space:]]}"}"
  if [[ "$trimmed" == *"}" ]]; then
    body="${trimmed%\}}"
    printf '%s,\n  "wallpaperPath": "%s"\n}\n' "$body" "$esc_w" >"$tmp_j"
  else
    printf '%s\n' "$payload" >"$tmp_j"
  fi
else
  printf '%s\n' "$payload" >"$tmp_j"
fi

chmod 644 "$tmp_j"
mv -f "$tmp_j" "$state_dir/theme.json"
trap - EXIT

# Clean up any legacy monitors.conf (forcing high-refresh desktop rules inside the greeter
# can trigger 'Input not supported' on DisplayPort monitors during greetd's VT handoff).
rm -f "$state_dir/monitors.conf" 2>/dev/null || true
