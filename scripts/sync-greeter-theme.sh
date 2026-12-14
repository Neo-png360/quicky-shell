#!/usr/bin/env bash
# Syncs Quicky's active visual theme, wallpaper, and login monitor into /var/lib/quicky-greeter/.
set -euo pipefail

strict=0
if [[ "${1:-}" == "--strict" ]]; then
  strict=1
  shift
fi

state_dir="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}"
payload="${1:-}"
wall_src="${2:-}"

if [[ ! -d "$state_dir" || ! -w "$state_dir" ]]; then
  (( strict )) && exit 2
  exit 0
fi
[[ -n "$payload" ]] || exit 0

tmp_w=""
tmp_j=""
cleanup() {
  [[ -n "$tmp_w" ]] && rm -f -- "$tmp_w" 2>/dev/null || true
  [[ -n "$tmp_j" ]] && rm -f -- "$tmp_j" 2>/dev/null || true
}
trap cleanup EXIT

wall_dst=""
if [[ -n "$wall_src" && -f "$wall_src" && -r "$wall_src" ]]; then
  wall_dst="$state_dir/wallpaper.img"
  same=0
  if [[ -f "$wall_dst" ]] && command -v cmp >/dev/null 2>&1 && cmp -s -- "$wall_src" "$wall_dst"; then
    same=1
  fi
  if (( ! same )); then
    tmp_w="$(mktemp "$state_dir/.wall.XXXXXX")"
    cp -- "$wall_src" "$tmp_w"
    chmod 644 -- "$tmp_w"
    mv -f -- "$tmp_w" "$wall_dst"
    tmp_w=""
  fi
else
  rm -f -- "$state_dir/wallpaper.img" 2>/dev/null || true
fi

tmp_j="$(mktemp "$state_dir/.theme.XXXXXX")"
if command -v python3 >/dev/null 2>&1; then
  python3 - "$payload" "$wall_dst" >"$tmp_j" <<'PY'
import json, sys
raw, wall = sys.argv[1], sys.argv[2]
try:
    obj = json.loads(raw)
    if not isinstance(obj, dict):
        obj = {}
except Exception:
    sys.stdout.write(raw + "\n")
    sys.exit(0)
if wall:
    obj["wallpaperPath"] = wall
else:
    obj.pop("wallpaperPath", None)
json.dump(obj, sys.stdout, indent=2)
sys.stdout.write("\n")
PY
elif [[ -n "$wall_dst" ]]; then
  esc_w="${wall_dst//\\/\\\\}"
  esc_w="${esc_w//\"/\\\"}"
  trimmed="${payload%"${payload##*[![:space:]]}"}"
  if [[ "$trimmed" =~ ^\{[[:space:]]*\}$ ]]; then
    printf '{\n  "wallpaperPath": "%s"\n}\n' "$esc_w" >"$tmp_j"
  elif [[ "$trimmed" == *"}" ]]; then
    body="${trimmed%\}}"
    printf '%s,\n  "wallpaperPath": "%s"\n}\n' "$body" "$esc_w" >"$tmp_j"
  else
    printf '%s\n' "$payload" >"$tmp_j"
  fi
else
  printf '%s\n' "$payload" >"$tmp_j"
fi

chmod 644 -- "$tmp_j"
mv -f -- "$tmp_j" "$state_dir/theme.json"
tmp_j=""

rm -f -- "$state_dir/monitors.conf" 2>/dev/null || true
