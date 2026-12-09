#!/usr/bin/env bash
# Discovers installed Wayland/X11 desktop sessions and login users for Quicky Greeter.
# Emits one JSON object on stdout: {"sessions":[...],"users":[...]}.

set -euo pipefail

json_escape() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/}"
  s="${s//$'\r'/}"
  printf '%s' "$s"
}

# Parse .desktop session files in /usr/share/wayland-sessions and /usr/share/xsessions.
declare -a sess_json=()
declare -A seen_sess=()

scan_dir() {
  local dir="$1" stype="$2"
  [[ -d "$dir" ]] || return 0
  local f
  for f in "$dir"/*.desktop; do
    [[ -r "$f" ]] || continue
    local in_entry=0 name="" exec_cmd="" desktop_names="" hidden="" nodisp="" try_exec=""
    while IFS= read -r line || [[ -n "$line" ]]; do
      line="${line%$'\r'}"
      if [[ "$line" == "[Desktop Entry]" ]]; then
        in_entry=1; continue
      elif [[ "$line" == \[*\] ]]; then
        (( in_entry )) && break
        continue
      fi
      (( in_entry )) || continue
      case "$line" in
        Name=*)         [[ -z "$name" ]] && name="${line#Name=}" ;;
        Exec=*)         [[ -z "$exec_cmd" ]] && exec_cmd="${line#Exec=}" ;;
        TryExec=*)      [[ -z "$try_exec" ]] && try_exec="${line#TryExec=}" ;;
        DesktopNames=*) [[ -z "$desktop_names" ]] && desktop_names="${line#DesktopNames=}" ;;
        Hidden=*)       hidden="${line#Hidden=}" ;;
        NoDisplay=*)    nodisp="${line#NoDisplay=}" ;;
      esac
    done < "$f"

    [[ "${hidden,,}" == "true" || "${nodisp,,}" == "true" ]] && continue
    [[ -n "$name" && -n "$exec_cmd" ]] || continue
    if [[ -n "$try_exec" ]] && ! command -v "$try_exec" >/dev/null 2>&1 && [[ ! -x "$try_exec" ]]; then
      continue
    fi

    # Strip freedesktop Exec field codes (%f, %F, %u, %U, etc.).
    exec_cmd="$(printf '%s' "$exec_cmd" | sed -E 's/[[:space:]]+%[a-zA-Z]//g')"
    local id
    id="$(basename "$f" .desktop)"
    local key="${stype}:${id}"
    [[ -n "${seen_sess[$key]+x}" ]] && continue
    seen_sess["$key"]=1

    local dname="${desktop_names%%;*}"
    [[ -z "$dname" ]] && dname="$id"
    local dnames="${desktop_names//;/:}"
    while [[ "$dnames" == :* ]]; do dnames="${dnames#:}"; done
    while [[ "$dnames" == *: ]]; do dnames="${dnames%:}"; done
    [[ -z "$dnames" ]] && dnames="$dname"

    local item
    printf -v item '{"id":"%s","name":"%s","exec":"%s","type":"%s","desktop":"%s","desktopNames":"%s"}' \
      "$(json_escape "$id")" \
      "$(json_escape "$name")" \
      "$(json_escape "$exec_cmd")" \
      "$(json_escape "$stype")" \
      "$(json_escape "$dname")" \
      "$(json_escape "$dnames")"
    # Put MangoWM sessions at the front so Mango is the default choice.
    if [[ "${id,,}" == *mango* || "${name,,}" == *mango* ]]; then
      sess_json=("$item" "${sess_json[@]+"${sess_json[@]}"}")
    else
      sess_json+=("$item")
    fi
  done
}

scan_dir "/usr/share/wayland-sessions" "wayland"
scan_dir "/usr/local/share/wayland-sessions" "wayland"
scan_dir "/usr/share/xsessions" "x11"
scan_dir "/usr/local/share/xsessions" "x11"

# Ensure MangoWM is always selectable even if a distro didn't install mango.desktop.
if [[ ${#sess_json[@]} -eq 0 ]]; then
  sess_json+=('{"id":"mango","name":"MangoWM","exec":"mango","type":"wayland","desktop":"mango","desktopNames":"mango:wlroots"}')
fi

# Discover human login accounts (UID 1000..65533 with an interactive login shell).
declare -a user_json=()
while IFS=: read -r uname _ uid _ gecos _ shell; do
  [[ "$uid" =~ ^[0-9]+$ ]] || continue
  (( uid >= 1000 && uid < 65534 )) || continue
  case "$shell" in
    */nologin|*/false|""|/bin/sync|/sbin/shutdown|/sbin/halt) continue ;;
  esac
  display="${gecos%%,*}"
  [[ -z "$display" ]] && display="$uname"
  local_item=""
  printf -v local_item '{"username":"%s","display":"%s"}' \
    "$(json_escape "$uname")" "$(json_escape "$display")"
  user_json+=("$local_item")
done < /etc/passwd

# Surface a fresh (<20s old) session launch failure on return to the greeter.
last_err=""
err_file="${QUICKY_GREETER_STATE:-/var/lib/quicky-greeter}/last-error"
if [[ -r "$err_file" ]]; then
  err_ts="" err_msg=""
  {
    IFS= read -r err_ts || true
    IFS= read -r err_msg || true
  } < "$err_file"
  if [[ "$err_ts" =~ ^[0-9]+$ && -n "$err_msg" ]]; then
    now_ts="$(date +%s)"
    age=$(( now_ts - err_ts ))
    if (( age >= 0 && age <= 20 )); then
      last_err="$err_msg"
    fi
  fi
fi

printf '{"sessions":['
for i in "${!sess_json[@]}"; do
  (( i > 0 )) && printf ','
  printf '%s' "${sess_json[$i]}"
done
printf '],"users":['
for i in "${!user_json[@]}"; do
  (( i > 0 )) && printf ','
  printf '%s' "${user_json[$i]}"
done
printf '],"lastError":"%s"}\n' "$(json_escape "$last_err")"
