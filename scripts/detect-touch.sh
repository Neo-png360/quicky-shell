#!/usr/bin/env bash
# Detects touchscreen, accelerometer, convertible chassis, and internal panel without root.
# Uses `mmsg get all-devices` when available and falls back to /sys/class/input bitmasks.
# Outputs a single compact JSON object on stdout.

set -euo pipefail

SYS_INPUT="${QUICKY_SYS_INPUT:-/sys/class/input}"
SYS_IIO="${QUICKY_SYS_IIO:-/sys/bus/iio/devices}"
SYS_DMI="${QUICKY_SYS_DMI:-/sys/class/dmi/id}"
SYS_DRM="${QUICKY_SYS_DRM:-/sys/class/drm}"

# Test whether bit $2 is set in a Linux sysfs space-separated hex bitmask ($1).
# Linux prints space-separated unsigned-long (32- or 64-bit) words, most-significant word first.
has_bit() {
  local mask="$1" bit="$2" bits_per_word="${3:-64}"
  local -a words=()
  read -r -a words <<<"$mask"
  local n="${#words[@]}"
  (( n > 0 )) || return 1
  local word_idx=$(( bit / bits_per_word ))
  local bit_idx=$(( bit % bits_per_word ))
  (( word_idx < n )) || return 1
  local hex="${words[n - 1 - word_idx]}"
  [[ "$hex" =~ ^[0-9a-fA-F]+$ ]] || return 1
  # Use base-16 arithmetic via 16# (bash handles 64-bit signed ints safely up to bit 62;
  # split into 32-bit chunks for bit 63 portability).
  local len="${#hex}"
  local chunk_hex=""
  if (( bit_idx < 32 )); then
    if (( len > 8 )); then
      chunk_hex="${hex:len-8:8}"
    else
      chunk_hex="$hex"
    fi
    (( (16#$chunk_hex >> bit_idx) & 1 ))
  else
    (( len > 8 )) || return 1
    chunk_hex="${hex:0:len-8}"
    (( (16#$chunk_hex >> (bit_idx - 32)) & 1 ))
  fi
}

BITS=64
if command -v getconf >/dev/null 2>&1; then
  b="$(getconf LONG_BIT 2>/dev/null || true)"
  [[ "$b" == "32" || "$b" == "64" ]] && BITS="$b"
fi

declare -a touch_names=()
declare -A seen_names=()

add_touch() {
  local name="$1"
  name="${name#"${name%%[![:space:]]*}"}"
  name="${name%"${name##*[![:space:]]*}"}"
  [[ -n "$name" ]] || return 0
  if [[ -z "${seen_names[$name]+x}" ]]; then
    seen_names["$name"]=1
    touch_names+=("$name")
  fi
}

# 1) Sysfs scan (no root or input-group membership required).
if [[ -d "$SYS_INPUT" ]]; then
  for evdir in "$SYS_INPUT"/event*; do
    dev="$evdir/device"
    [[ -d "$dev" && -r "$dev/properties" && -r "$dev/capabilities/ev" ]] || continue
    props="$(<"$dev/properties")" 2>/dev/null || continue
    ev_mask="$(<"$dev/capabilities/ev")" 2>/dev/null || continue
    # INPUT_PROP_DIRECT = 1, EV_ABS = 3
    has_bit "$props" 1 "$BITS" || continue
    has_bit "$ev_mask" 3 "$BITS" || continue

    key_mask=""
    abs_mask=""
    [[ -r "$dev/capabilities/key" ]] && key_mask="$(<"$dev/capabilities/key")" 2>/dev/null || true
    [[ -r "$dev/capabilities/abs" ]] && abs_mask="$(<"$dev/capabilities/abs")" 2>/dev/null || true

    # BTN_TOUCH = 330, BTN_TOOL_PEN = 320, BTN_TOOL_FINGER = 325, ABS_MT_POSITION_X = 53
    has_btn_touch=0; has_mt=0; has_pen=0; has_finger=0
    has_bit "$key_mask" 330 "$BITS" && has_btn_touch=1
    has_bit "$abs_mask" 53 "$BITS" && has_mt=1
    has_bit "$key_mask" 320 "$BITS" && has_pen=1
    has_bit "$key_mask" 325 "$BITS" && has_finger=1

    # Require BTN_TOUCH or multitouch, and skip pure stylus-only digitizers.
    if (( has_mt || (has_btn_touch && (!has_pen || has_finger)) )); then
      name="Touchscreen"
      [[ -r "$dev/name" ]] && IFS= read -r name <"$dev/name" 2>/dev/null || true
      add_touch "$name"
    fi
  done
fi

# 2) Optional MangoWM IPC check (picks up virtual/libinput-grouped touch devices too).
if command -v mmsg >/dev/null 2>&1 && [[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ]] && command -v python3 >/dev/null 2>&1; then
  mmsg_out="$(timeout 2 mmsg get all-devices 2>/dev/null || true)"
  if [[ -n "$mmsg_out" ]]; then
    while IFS= read -r name; do
      add_touch "$name"
    done < <(python3 -c '
import json, sys
try:
    d = json.loads(sys.stdin.read())
except Exception:
    sys.exit(0)
items = d if isinstance(d, list) else d.get("devices", []) if isinstance(d, dict) else []
for it in items:
    if not isinstance(it, dict): continue
    types = it.get("types") or ([it.get("type")] if it.get("type") else [])
    if "touch" in types:
        n = str(it.get("name") or "").strip()
        if n: print(n)
' <<<"$mmsg_out" 2>/dev/null || true)
  fi
fi

# 3) Accelerometer via IIO sysfs.
has_accel=0
if [[ -d "$SYS_IIO" ]]; then
  for f in "$SYS_IIO"/iio:device*/in_accel_* "$SYS_IIO"/iio:device*/name; do
    [[ -e "$f" ]] || continue
    if [[ "$f" == */in_accel_* ]]; then
      has_accel=1
      break
    fi
    if grep -qiE 'accel|imu' "$f" 2>/dev/null; then
      has_accel=1
      break
    fi
  done
fi

# 4) Convertible / tablet / detachable DMI chassis type (30=tablet, 31=convertible, 32=detachable).
is_convertible=0
if [[ -r "$SYS_DMI/chassis_type" ]]; then
  IFS= read -r chassis <"$SYS_DMI/chassis_type" 2>/dev/null || chassis=""
  case "$chassis" in
    30|31|32) is_convertible=1 ;;
  esac
fi

# 5) Internal laptop panel (eDP / LVDS / DSI) from DRM sysfs.
internal_output=""
if [[ -d "$SYS_DRM" ]]; then
  for conn in "$SYS_DRM"/card*-eDP-* "$SYS_DRM"/card*-LVDS-* "$SYS_DRM"/card*-DSI-*; do
    [[ -d "$conn" ]] || continue
    if [[ -r "$conn/status" ]]; then
      IFS= read -r st <"$conn/status" 2>/dev/null || st=""
      [[ "$st" == "disconnected" ]] && continue
    fi
    base="$(basename "$conn")"
    internal_output="${base#card*-}"
    break
  done
fi

# 6) Check optional helper binaries.
has_monitor_sensor=0
command -v monitor-sensor >/dev/null 2>&1 && has_monitor_sensor=1
has_wlr_randr=0
command -v wlr-randr >/dev/null 2>&1 && has_wlr_randr=1
has_wtype=0
command -v wtype >/dev/null 2>&1 && has_wtype=1
has_ydotool=0
command -v ydotool >/dev/null 2>&1 && has_ydotool=1

# Escape JSON string safely without external dependencies.
json_esc() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\t'/\\t}"
  s="${s//$'\r'/}"
  s="${s//$'\n'/ }"
  printf '%s' "$s"
}

devices_json="["
for i in "${!touch_names[@]}"; do
  (( i > 0 )) && devices_json+=","
  devices_json+="\"$(json_esc "${touch_names[$i]}")\""
done
devices_json+="]"

printf '{"hasTouchscreen":%s,"devices":%s,"hasAccelerometer":%s,"isConvertible":%s,"internalOutput":"%s","hasMonitorSensor":%s,"hasWlrRandr":%s,"hasWtype":%s,"hasYdotool":%s}\n' \
  "$( (( ${#touch_names[@]} > 0 )) && echo true || echo false )" \
  "$devices_json" \
  "$( (( has_accel )) && echo true || echo false )" \
  "$( (( is_convertible )) && echo true || echo false )" \
  "$(json_esc "$internal_output")" \
  "$( (( has_monitor_sensor )) && echo true || echo false )" \
  "$( (( has_wlr_randr )) && echo true || echo false )" \
  "$( (( has_wtype )) && echo true || echo false )" \
  "$( (( has_ydotool )) && echo true || echo false )"
