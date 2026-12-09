#!/usr/bin/env bash
# Syncs Quicky's active visual theme, wallpaper, and MangoWM monitor rules into
# /var/lib/quicky-greeter/ (readable by `greeter`).
# Silently exits 0 when the greeter state directory is not installed or not writable.
# Usage: sync-greeter-theme.sh <theme_json_payload> [wallpaper_source_path] [mango_cfg_dir]

set -euo pipefail

state_dir="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}"
payload="${1:-}"
wall_src="${2:-}"
mango_dir="${3:-${XDG_CONFIG_HOME:-$HOME/.config}/mango}"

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

# Extract MangoWM monitor rules recursively so the greeter matches desktop resolution & refresh rate
# (prevents monitor resync flicker on login handoff).
mango_home="${mango_dir%/.config/mango}"
[[ "$mango_home" == "$mango_dir" ]] && mango_home="$HOME"
declare -A visited_cfg=()
declare -a mon_rules=()

collect_monitor_rules() {
  local cfg="$1" depth="${2:-0}"
  (( depth > 8 )) && return 0
  [[ -f "$cfg" && -r "$cfg" ]] || return 0
  local real
  real="$(readlink -f "$cfg" 2>/dev/null || printf '%s' "$cfg")"
  [[ -n "${visited_cfg[$real]+x}" ]] && return 0
  visited_cfg["$real"]=1

  local cfg_dir
  cfg_dir="$(dirname "$real")"
  local line trimmed inc target
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    # Strip leading whitespace.
    trimmed="${line#"${line%%[![:space:]]*}"}"
    [[ -z "$trimmed" || "$trimmed" == \#* ]] && continue

    if [[ "$trimmed" =~ ^(source|source_optional)[[:space:]]*=[[:space:]]*(.+)$ ]]; then
      inc="${BASH_REMATCH[2]}"
      inc="${inc%%#*}"
      inc="${inc%"${inc##*[![:space:]]}"}"
      inc="${inc#\"}" ; inc="${inc%\"}"
      inc="${inc#\'}" ; inc="${inc%\'}"
      [[ -z "$inc" ]] && continue
      if [[ "$inc" == "~/"* ]]; then
        target="$mango_home/${inc#\~/}"
      elif [[ "$inc" == /* ]]; then
        target="$inc"
      else
        target="$cfg_dir/$inc"
      fi
      collect_monitor_rules "$target" $((depth + 1))
    elif [[ "$trimmed" =~ ^(monitor_rule|monitorrule)[[:space:]]*=[[:space:]]*(.+)$ ]]; then
      # Skip lines referencing unexpanded config variables ($var) or private home ICC paths.
      [[ "$trimmed" =~ \$[A-Za-z_] ]] && continue
      [[ "$trimmed" == *"icc:/home/"* || "$trimmed" == *"icc:~/"* ]] && continue
      mon_rules+=("$trimmed")
    fi
  done < "$real"
}

collect_monitor_rules "$mango_dir/config.conf" 0

tmp_m="$(mktemp "$state_dir/.monitors.XXXXXX")"
trap 'rm -f "$tmp_m"' EXIT
{
  printf '# Auto-synced from %s/config.conf by quicky-shell (matches desktop mode to prevent modeset flicker).\n' "$mango_dir"
  for r in "${mon_rules[@]+"${mon_rules[@]}"}"; do
    printf '%s\n' "$r"
  done
} >"$tmp_m"
chmod 644 "$tmp_m"
mv -f "$tmp_m" "$state_dir/monitors.conf"
trap - EXIT
