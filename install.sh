#!/usr/bin/env bash
# Floating Islands (Quickshell bar for MangoWM) — installer for Arch-based systems (Arch, CachyOS, ...).
#
# What it does:
#   1. installs dependencies listed in DEPS below (skips laptop-only tools on desktops,
#      skips nvidia-utils without an NVIDIA GPU, skips libpulse if wpctl is present),
#   2. installs into ~/.config/quickshell/quicky, adds a `quicky` launcher on PATH
#      (/usr/local/bin/quicky), and removes the downloaded source folder,
#   3. cleans up leftovers (migrates older root installs, keeps existing config.json).
#
# RULE: when a feature starts using a new program, add a line to DEPS (and to README "Requirements").
#
# Usage:
#   bash install.sh                 install everything (dependencies + files) and remove source folder
#   bash install.sh --keep-source   keep the downloaded source folder after installing
#   bash install.sh --required      only REQUIRED packages (skip optional ones)
#   bash install.sh --deps-only     install dependencies, do not copy files
#   bash install.sh --check         only report what is missing, change nothing
#   bash install.sh --rebuild       rebuild quickshell (fixes "built against Qt x but system has Qt y")
#   bash install.sh --laptop        force laptop mode   (default: auto-detected from battery/chassis)
#   bash install.sh --desktop       force desktop mode  (skips power-profiles-daemon, brightnessctl, upower)
#   INSTALL_DIR=/other/path bash install.sh     install somewhere else

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.config/quickshell/quicky}"
BIN_DIR="${BIN_DIR:-/usr/local/bin}"
MARKER=".floating-islands"      # marks a folder created by this installer
tmp_bin=""
stage_dir=""
trap '[[ -n "$tmp_bin" ]] && rm -f "$tmp_bin"; [[ -n "$stage_dir" ]] && rm -rf "$stage_dir"' EXIT

# kind | command to look for | package | what it is used for
# kind: req = required, opt = optional, lap = laptop-only (skipped on desktops),
#       nv  = NVIDIA GPU only (skipped without an NVIDIA PCI device),
#       alt = optional fallback (skipped when PipeWire's wpctl is present)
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
  "alt|pactl|libpulse|volume + mic control on PulseAudio (fallback for wpctl)"
  "req|nmcli|networkmanager|Wi-Fi menu + ethernet icon"
  "lap|powerprofilesctl|power-profiles-daemon|laptop power profiles (power menu)"
  "lap|brightnessctl|brightnessctl|screen brightness badge/menu (laptops)"
  "lap|upower|upower|laptop battery badge (UPower daemon over DBus)"
  "nv|nvidia-smi|nvidia-utils|GPU usage badge (NVIDIA)"
  "opt|wl-paste|wl-clipboard|RAM-only clipboard manager + screenshot copy (text + images)"
  "opt|notify-send|libnotify|screenshot notifications + \"Send a test notification\" button"
  "opt|grim|grim|screenshots (quicky screenshot)"
  "opt|slurp|slurp|region selection for screenshots (quicky screenshot)"
  "opt|hyprpicker|hyprpicker|freeze screen during region screenshot (official Arch extra alternative to wayfreeze)"
  "opt|-|bluez|Bluetooth badge/menu (BlueZ daemon over DBus; needs bluetooth.service)"
  "opt|-|noto-fonts|default font (Noto Sans)"
  "opt|fc-list|fontconfig|font list in Settings → Size (hides bitmap and non-Latin fonts)"
  "opt|cava|cava|audio visualizer in the Spotify popup"
)

MODE="install"       # install | check | rebuild
WITH_OPT=1
COPY_FILES=1
KEEP_SRC=0
RESTART=0
IS_LAPTOP=""         # "" = auto-detect, 1 = laptop, 0 = desktop
for arg in "$@"; do
  case "$arg" in
    --check) MODE="check" ;;
    --required) WITH_OPT=0 ;;
    --all) WITH_OPT=1 ;;
    --deps-only) COPY_FILES=0 ;;
    --keep-source) KEEP_SRC=1 ;;
    --restart) RESTART=1 ;;
    --rebuild) MODE="rebuild" ;;
    --laptop) IS_LAPTOP=1 ;;
    --desktop) IS_LAPTOP=0 ;;
    -h|--help) sed -n '2,/^$/p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if (( EUID == 0 )); then
  echo "Do not run this as root: it installs into your home and uses sudo only when needed." >&2
  exit 1
fi

# Arch, CachyOS, EndeavourOS, Manjaro ... (anything with pacman).
if ! command -v pacman >/dev/null 2>&1; then
  echo "This installer supports Arch-based systems (Arch, CachyOS, ...) only: pacman not found." >&2
  echo "Install the packages listed in DEPS manually, then copy this folder to $INSTALL_DIR." >&2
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

ask_yn() {
  local ans=""
  read -r -p "$1 [y/N] " ans || ans=""
  [[ "$ans" =~ ^[Yy]$ ]]
}

rebuild_quickshell() {
  local pkg
  pkg="$(pacman -Qqo "$(command -v qs 2>/dev/null || true)" 2>/dev/null || echo quickshell)"
  if pacman -Qm "$pkg" >/dev/null 2>&1; then
    # AUR / foreign package (e.g. quickshell-git): rebuild via AUR helper.
    if command -v paru >/dev/null 2>&1; then
      paru -S --rebuild "$pkg"
    elif command -v yay >/dev/null 2>&1; then
      yay -S --rebuild --answerclean All "$pkg"
    else
      echo "Need paru or yay to rebuild AUR package $pkg." >&2
      return 1
    fi
  else
    # Official repo binary package (e.g. Arch extra/quickshell): paru --rebuild only
    # re-downloads the same binary, so build Arch's official PKGBUILD from source.
    echo "Building $pkg from Arch PKGBUILD against your current Qt..."
    (
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT INT TERM
      git clone --depth 1 https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git "$tmp/quickshell"
      cd "$tmp/quickshell"
      makepkg -si --needed
    )
  fi
}

if [[ "$MODE" == "rebuild" ]]; then
  rebuild_quickshell
  exit 0
fi

# Load installed package names once (avoids opening the pacman DB once per dependency).
declare -A INSTALLED_PKGS=()
refresh_pkg_cache() {
  local p
  INSTALLED_PKGS=()
  while IFS= read -r p; do
    [[ -n "$p" ]] && INSTALLED_PKGS["$p"]=1
  done < <(pacman -Qq 2>/dev/null || true)
}
have_pkg() { [[ -n "${INSTALLED_PKGS[$1]+x}" ]]; }
refresh_pkg_cache

# Hardware detection using pure shell builtins (zero subprocess forks).
# Portable DMI chassis types: 8 portable, 9 laptop, 10 notebook, 14 sub-notebook, 30-32 tablet/convertible.
detect_laptop() {
  local ps val=""
  for ps in /sys/class/power_supply/*; do
    [[ -r "$ps/type" ]] || continue
    read -r val < "$ps/type" 2>/dev/null || continue
    [[ "$val" == "Battery" ]] || continue
    if [[ -r "$ps/scope" ]]; then
      read -r val < "$ps/scope" 2>/dev/null || val=""
      [[ "$val" == "Device" ]] && continue   # wireless mouse / headset battery
    fi
    return 0
  done
  if [[ -r /sys/class/dmi/id/chassis_type ]]; then
    read -r val < /sys/class/dmi/id/chassis_type 2>/dev/null || val=""
    case "$val" in 8|9|10|14|30|31|32) return 0 ;; esac
  fi
  return 1
}

detect_nvidia() {
  local f val=""
  for f in /sys/bus/pci/devices/*/vendor; do
    [[ -r "$f" ]] || continue
    read -r val < "$f" 2>/dev/null || continue
    [[ "$val" == "0x10de" ]] && return 0
  done
  return 1
}

if [[ -z "$IS_LAPTOP" ]]; then
  if detect_laptop; then IS_LAPTOP=1; else IS_LAPTOP=0; fi
  how="auto-detected"
else
  how="forced"
fi
if detect_nvidia; then HAS_NVIDIA=1; else HAS_NVIDIA=0; fi
if command -v wpctl >/dev/null 2>&1; then HAS_WPCTL=1; else HAS_WPCTL=0; fi
if command -v pactl >/dev/null 2>&1; then HAS_PACTL=1; else HAS_PACTL=0; fi

echo "Machine: $( (( IS_LAPTOP )) && echo laptop || echo desktop ) ($how; override with --laptop / --desktop)"
echo

# ── 1. Dependencies ─────────────────────────────────────────────
missing_req=()
missing_opt=()
manual=()
declare -A seen_req=()
declare -A seen_opt=()

printf '%-4s %-18s %-24s %s\n' "" "COMMAND" "PACKAGE" "USED FOR"
for entry in "${DEPS[@]}"; do
  IFS='|' read -r kind cmd pkg desc <<<"$entry"
  ok=0
  if [[ "$cmd" == "-" ]]; then
    have_pkg "$pkg" && ok=1
  else
    command -v "$cmd" >/dev/null 2>&1 && ok=1
  fi

  skip_reason=""
  if (( ! ok )); then
    case "$kind" in
      lap) (( ! IS_LAPTOP )) && skip_reason="skipped: desktop" ;;
      nv)  (( ! HAS_NVIDIA )) && skip_reason="skipped: no NVIDIA GPU" ;;
      alt) (( HAS_WPCTL )) && skip_reason="skipped: wpctl present" ;;
      req) [[ "$cmd" == "wpctl" ]] && (( HAS_PACTL )) && skip_reason="skipped: pactl present" ;;
    esac
  fi

  if (( ok )); then
    mark="ok"
  elif [[ -n "$skip_reason" ]]; then
    mark="  "
  elif [[ "$pkg" == "-" ]]; then
    mark="!!"; manual+=("$cmd ($desc)")
  elif [[ "$kind" == "req" ]]; then
    mark="!!"
    if [[ -z "${seen_req[$pkg]+x}" ]]; then
      seen_req["$pkg"]=1; missing_req+=("$pkg")
    fi
  else
    mark="--"
    if [[ -z "${seen_opt[$pkg]+x}" ]]; then
      seen_opt["$pkg"]=1; missing_opt+=("$pkg")
    fi
  fi

  if [[ -n "$skip_reason" ]]; then
    note=" [$skip_reason]"
  else
    case "$kind" in
      opt|alt) note=' [optional]' ;;
      lap)     note=' [optional, laptop]' ;;
      nv)      note=' [optional, NVIDIA]' ;;
      *)       note='' ;;
    esac
  fi
  printf '%-4s %-18s %-24s %s%s\n' "$mark" "$cmd" "$pkg" "$desc" "$note"
done
echo

for m in "${manual[@]+"${manual[@]}"}"; do
  echo "Install manually: $m"
done

to_install=("${missing_req[@]+"${missing_req[@]}"}")
if (( WITH_OPT )); then
  to_install+=("${missing_opt[@]+"${missing_opt[@]}"}")
elif (( ${#missing_opt[@]} )); then
  echo "Optional, not installed: ${missing_opt[*]}  (run without --required to install them)"
fi

if (( ${#to_install[@]} == 0 )); then
  echo "All dependencies are installed."
elif [[ "$MODE" == "check" ]]; then
  echo "Would install: ${to_install[*]}"
else
  echo "Installing: ${to_install[*]}"
  "${PM[@]}" "${to_install[@]}"
  refresh_pkg_cache
fi

# Services the bar needs running.
if [[ "$MODE" == "install" ]] && (( IS_LAPTOP )) && command -v powerprofilesctl >/dev/null 2>&1 \
   && ! systemctl is-enabled --quiet power-profiles-daemon 2>/dev/null; then
  if ask_yn "Enable and start power-profiles-daemon now?"; then
    sudo systemctl enable --now power-profiles-daemon
  fi
fi
if [[ "$MODE" == "install" ]] && have_pkg bluez \
   && ! systemctl is-enabled --quiet bluetooth 2>/dev/null; then
  if ask_yn "Enable and start bluetooth.service now?"; then
    sudo systemctl enable --now bluetooth
  fi
fi
if [[ "$MODE" == "install" ]] && command -v nmcli >/dev/null 2>&1 \
   && ! systemctl is-active --quiet NetworkManager 2>/dev/null; then
  echo "Note: NetworkManager is installed but not running (sudo systemctl enable --now NetworkManager)."
fi

# Detect Qt build/runtime mismatch ("Quickshell was built against Qt X ... updated to Qt Y").
if command -v qs >/dev/null 2>&1; then
  qs_ver_out="$(timeout 3 qs -V 2>&1 || true)"
  if grep -qi "built against Qt" <<<"$qs_ver_out"; then
    echo
    echo "Warning: Quickshell was built against an older Qt version:"
    grep -i "built against Qt" <<<"$qs_ver_out"
    if [[ "$MODE" == "check" ]]; then
      echo "Run 'bash install.sh --rebuild' to rebuild quickshell against your current Qt."
    elif ask_yn "Rebuild quickshell against your current Qt now?"; then
      rebuild_quickshell
    fi
  fi
fi

# ── 2. Files ────────────────────────────────────────────────────
if [[ "$MODE" == "check" ]]; then
  echo "Would install the files to: $INSTALL_DIR"
  echo "Would install launcher command to: $BIN_DIR/quicky"
  if (( ! KEEP_SRC )) && [[ "$SRC" != "$(readlink -f "$INSTALL_DIR" 2>/dev/null || echo "$INSTALL_DIR")" ]]; then
    echo "Would remove downloaded folder: $SRC"
  fi
  exit 0
fi
if (( ! COPY_FILES )); then
  exit 0
fi

echo
removed_src=0
old_root="$HOME/.config/quickshell"
real_old="$(readlink -f "$old_root" 2>/dev/null || echo "$old_root")"
real_dst="$(readlink -f "$INSTALL_DIR" 2>/dev/null || echo "$INSTALL_DIR")"
real_src="$(readlink -f "$SRC" 2>/dev/null || echo "$SRC")"

if [[ "$real_src" == "$real_dst" ]]; then
  echo "Already running from $INSTALL_DIR: nothing to copy."
else
  # Leftover cleanup: a symlink (e.g. to an old dev folder) is only removed, never its target.
  if [[ -L "$INSTALL_DIR" ]]; then
    echo "Removing old symlink $INSTALL_DIR -> $(readlink "$INSTALL_DIR")"
    rm "$INSTALL_DIR"
  fi

  if [[ -d "$INSTALL_DIR" && ! -e "$INSTALL_DIR/$MARKER" ]]; then
    # Someone else's config: keep it, never delete it.
    backup="$INSTALL_DIR.bak-$(date +%Y%m%d-%H%M%S)"
    echo "Existing Quickshell config found, moving it to $backup"
    mv "$INSTALL_DIR" "$backup"
  fi

  if [[ -d "$INSTALL_DIR" ]]; then
    # Previous install of this bar: update files atomically in place (never rm -rf before copy,
    # so a live Quickshell hot-reload never sees missing bar/Bar.qml mid-install).
    echo "Updating $INSTALL_DIR (config.json is kept)"
  else
    echo "Installing to $INSTALL_DIR"
    mkdir -p "$INSTALL_DIR"
  fi

  # Migrate from an older install placed directly in ~/.config/quickshell:
  # Quickshell ignores named configs (`qs -c quicky`) while ~/.config/quickshell/shell.qml exists.
  migrating_root=0
  if [[ "$real_dst" != "$real_old" && -e "$old_root/$MARKER" ]]; then
    migrating_root=1
    if [[ ! -e "$INSTALL_DIR/config.json" && -f "$old_root/config.json" ]]; then
      echo "Migrating config.json from $old_root"
      cp "$old_root/config.json" "$INSTALL_DIR/config.json"
    fi
  fi

  stage_dir="$(mktemp -d "$(dirname "$INSTALL_DIR")/.quicky-stage.XXXXXX")"
  tar -C "$SRC" --exclude=./.git --exclude=./.claude --exclude=./config.json -cf - . \
    | tar -C "$stage_dir" -xf -

  declare -A keep_files=()
  while IFS= read -r -d '' rel; do
    rel="${rel#./}"
    [[ -n "$rel" ]] && mkdir -p "$INSTALL_DIR/$rel"
  done < <(cd "$stage_dir" && find . -mindepth 1 -type d -print0)

  while IFS= read -r -d '' rel; do
    rel="${rel#./}"
    keep_files["$rel"]=1
    [[ "$rel" == "shell.qml" ]] && continue
    mv -f "$stage_dir/$rel" "$INSTALL_DIR/$rel"
  done < <(cd "$stage_dir" && find . -type f -print0)

  # Move shell.qml last so Quickshell's file watcher sees all supporting files already in place.
  if [[ -f "$stage_dir/shell.qml" ]]; then
    mv -f "$stage_dir/shell.qml" "$INSTALL_DIR/shell.qml"
  fi
  touch "$INSTALL_DIR/$MARKER"

  while IFS= read -r -d '' rel; do
    rel="${rel#./}"
    [[ "$rel" == "config.json" || "$rel" == "$MARKER" || "$rel" == themes/*.json ]] && continue
    [[ -z "${keep_files[$rel]+x}" ]] && rm -f "$INSTALL_DIR/$rel"
  done < <(cd "$INSTALL_DIR" && find . -type f -print0)
  find "$INSTALL_DIR" -mindepth 1 -type d -empty -delete
  rm -rf "$stage_dir"
  stage_dir=""

  if (( migrating_root )); then
    echo "Cleaning up old install in $old_root (keeping named configs)"
    while IFS= read -r -d '' entry; do
      real_entry="$(readlink -f "$entry" 2>/dev/null || echo "$entry")"
      [[ "$real_entry" == "$real_dst" || "$real_entry" == "$real_src" ]] && continue
      [[ -d "$entry" && -e "$entry/shell.qml" ]] && continue
      rm -rf "$entry"
    done < <(find "$old_root" -mindepth 1 -maxdepth 1 -print0)
  fi

  repo_url="${QUICKY_REPO:-https://github.com/Neo-png360/quicky-shell}"
  repo_url="${repo_url%.git}"
  repo_branch="${QUICKY_BRANCH:-$(git -C "$SRC" rev-parse --abbrev-ref HEAD 2>/dev/null || true)}"
  [[ -z "$repo_branch" || "$repo_branch" == "HEAD" ]] && repo_branch="experimental"

  if (( ! KEEP_SRC )); then
    real_home="$(readlink -f "$HOME")"
    if [[ -n "$real_src" && "$real_src" != "/" && "$real_src" != "$real_home" \
          && "$real_src" != "$real_dst" && "$real_dst" != "$real_src"/* ]]; then
      echo "Removing downloaded folder $SRC"
      cd "$HOME"
      rm -rf "$SRC"
      removed_src=1
    fi
  fi
fi

# ── 3. Launcher command on PATH (`quicky`) ──────────────────────
repo_url="${repo_url:-${QUICKY_REPO:-https://github.com/Neo-png360/quicky-shell}}"
repo_url="${repo_url%.git}"
if [[ -z "${repo_branch:-}" ]]; then
  repo_branch="${QUICKY_BRANCH:-$(git -C "$SRC" rev-parse --abbrev-ref HEAD 2>/dev/null || true)}"
  [[ -z "$repo_branch" || "$repo_branch" == "HEAD" ]] && repo_branch="experimental"
fi

tmp_bin="$(mktemp)"
if [[ "$INSTALL_DIR" == "$HOME/.config/quickshell/quicky" ]]; then
  dir_line='DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/quicky"'
else
  printf -v dir_line 'DIR=%q' "$INSTALL_DIR"
fi
printf -v repo_line 'REPO="${QUICKY_REPO:-%s}"' "$repo_url"
printf -v branch_line 'BRANCH="${QUICKY_BRANCH:-%s}"' "$repo_branch"

{
  printf '#!/usr/bin/env bash\n'
  printf '%s\n' "$dir_line"
  cat <<'WRAPPER_HEAD'
if [[ "${1:-}" == "screenshot" ]]; then
  shift
  exec bash "$DIR/scripts/screenshot.sh" "$@"
fi
if [[ "${1:-}" == "update" ]]; then
  set -euo pipefail
  shift
WRAPPER_HEAD
  printf '  %s\n' "$repo_line"
  printf '  REPO="${REPO%%.git}"\n'
  printf '  %s\n' "$branch_line"
  cat <<'WRAPPER_TAIL'
  ARCHIVE="$REPO/archive/refs/heads/$BRANCH.tar.gz"
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/quicky-update.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT INT TERM
  mkdir -p "$tmp/src"
  echo "Updating quicky-shell ($BRANCH)..."
  if command -v curl >/dev/null 2>&1 && curl -fsSL "$ARCHIVE" -o "$tmp/src.tar.gz" 2>/dev/null; then
    tar -xz --strip-components=1 -C "$tmp/src" -f "$tmp/src.tar.gz"
  elif command -v wget >/dev/null 2>&1 && wget -qO "$tmp/src.tar.gz" "$ARCHIVE" 2>/dev/null; then
    tar -xz --strip-components=1 -C "$tmp/src" -f "$tmp/src.tar.gz"
  elif command -v git >/dev/null 2>&1 && rm -rf "$tmp/src" && {
    GIT_TERMINAL_PROMPT=0 git -c credential.helper= clone --depth 1 --branch "$BRANCH" "$REPO.git" "$tmp/src" 2>/dev/null ||
    { rm -rf "$tmp/src" && GIT_TERMINAL_PROMPT=0 git clone --depth 1 --branch "$BRANCH" "$REPO.git" "$tmp/src" 2>/dev/null; };
  }; then
    :
  else
    echo "Error: failed to download quicky-shell ($BRANCH) without login." >&2
    echo "Check your internet connection, or make sure $REPO is public on GitHub." >&2
    exit 1
  fi
  INSTALL_DIR="$DIR" BIN_DIR="$(cd "$(dirname "$0")" && pwd)" QUICKY_REPO="$REPO" QUICKY_BRANCH="$BRANCH" \
    bash "$tmp/src/install.sh" --keep-source --restart "$@"
  exit 0
fi
exec qs -p "$DIR" "$@"
WRAPPER_TAIL
} >"$tmp_bin"

installed_bin=""
if [[ -f "$BIN_DIR/quicky" ]] && cmp -s "$tmp_bin" "$BIN_DIR/quicky"; then
  installed_bin="$BIN_DIR/quicky"
  echo "Launcher command already up to date: $installed_bin"
elif [[ ! -e "$BIN_DIR/quicky" && -f "$HOME/.local/bin/quicky" ]] && cmp -s "$tmp_bin" "$HOME/.local/bin/quicky"; then
  installed_bin="$HOME/.local/bin/quicky"
  echo "Launcher command already up to date: $installed_bin"
elif [[ -w "$BIN_DIR" ]] || ([[ ! -e "$BIN_DIR" ]] && [[ -w "$(dirname "$BIN_DIR")" ]]); then
  install -Dm755 "$tmp_bin" "$BIN_DIR/quicky"
  installed_bin="$BIN_DIR/quicky"
  echo "Installed launcher command: $installed_bin"
elif sudo install -Dm755 "$tmp_bin" "$BIN_DIR/quicky" 2>/dev/null; then
  installed_bin="$BIN_DIR/quicky"
  echo "Installed launcher command: $installed_bin"
else
  install -Dm755 "$tmp_bin" "$HOME/.local/bin/quicky"
  installed_bin="$HOME/.local/bin/quicky"
  echo "Installed launcher command: $installed_bin"
fi
rm -f "$tmp_bin"
tmp_bin=""

if [[ "$real_dst" != "$real_old" && -e "$old_root/shell.qml" ]]; then
  echo
  echo "Warning: $old_root/shell.qml exists; Quickshell ignores 'qs -c quicky' while a root shell.qml is present."
  echo "Use 'quicky' (or move/remove $old_root/shell.qml)."
fi

# ── 4. MangoWM config ───────────────────────────────────────────
mango_dir="${XDG_CONFIG_HOME:-$HOME/.config}/mango"
mango_cfg_dir="$mango_dir/cfg"
mango_quicky="$mango_cfg_dir/quicky-quickshell.conf"
mango_theme="$mango_cfg_dir/quicky-theme.conf"
mango_main="$mango_dir/config.conf"
source_line="source = ./cfg/quicky-quickshell.conf"
if [[ "$mango_dir" == "$HOME/.config/mango" ]]; then
  theme_source_line="source = ~/.config/mango/cfg/quicky-theme.conf"
else
  theme_source_line="source = $mango_theme"
fi

mkdir -p "$mango_cfg_dir"
if [[ ! -f "$mango_theme" ]]; then
  printf '# Auto-generated by quicky-shell (Settings -> Theme -> Sync window borders).\n' >"$mango_theme"
fi
start_bind_line="bindr=SUPER,Super_L,spawn,quicky ipc call bar toggleMenu start"
mango_changed=0
if [[ ! -f "$mango_quicky" ]]; then
  cat >"$mango_quicky" <<MANGO_CONF
exec_once = quicky
$start_bind_line
bind=SUPER+SHIFT,s,spawn,quicky screenshot
bind=SUPER,p,spawn,quicky ipc call bar togglePower
bind=SUPER,v,spawn,quicky ipc call bar toggleMenu clipboard
bind=SUPER,Escape,spawn,quicky ipc call bar toggleMenu settings
bind=SUPER,d,spawn,quicky ipc call bar toggleMenu launcher
$theme_source_line
MANGO_CONF
  mango_changed=1
  echo "Created MangoWM config: $mango_quicky"
else
  if ! grep -Eq 'toggleMenu[[:space:]]+start([[:space:]]|$)' "$mango_quicky"; then
    if [[ -s "$mango_quicky" && "$(tail -c 1 "$mango_quicky" | wc -l)" -eq 0 ]]; then
      printf '\n' >>"$mango_quicky"
    fi
    printf '%s\n' "$start_bind_line" >>"$mango_quicky"
    mango_changed=1
  fi
  if ! grep -Eq '^[[:space:]]*source[[:space:]]*=.*quicky-theme\.conf([[:space:]]|$)' "$mango_quicky"; then
    if [[ -s "$mango_quicky" && "$(tail -c 1 "$mango_quicky" | wc -l)" -eq 0 ]]; then
      printf '\n' >>"$mango_quicky"
    fi
    printf '%s\n' "$theme_source_line" >>"$mango_quicky"
    mango_changed=1
  fi
  echo "MangoWM config already exists: $mango_quicky (kept)"
fi

if [[ -f "$mango_main" ]] && grep -Eq '^[[:space:]]*source[[:space:]]*=[[:space:]]*\./cfg/quicky-quickshell\.conf([[:space:]]|$)' "$mango_main"; then
  echo "MangoWM config already sources $mango_quicky"
else
  if [[ -s "$mango_main" && "$(tail -c 1 "$mango_main" | wc -l)" -eq 0 ]]; then
    printf '\n' >>"$mango_main"
  fi
  printf '%s\n' "$source_line" >>"$mango_main"
  mango_changed=1
  echo "Added '$source_line' to $mango_main"
fi
if (( mango_changed )) && command -v mmsg >/dev/null 2>&1 && [[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ]]; then
  mmsg dispatch reload_config >/dev/null 2>&1 || true
fi

# ── 5. Weather location (opt-in IP geolocation or manual location) ──
cfg_file="$INSTALL_DIR/config.json"
if [[ -t 0 && "$MODE" == "install" ]] && ! grep -q '"weatherAutoLocation"' "$cfg_file" 2>/dev/null; then
  echo
  echo "Weather widget (Calendar menu):"
  weather_auto="false"
  weather_loc=""
  if ask_yn "Allow automatic IP geolocation for weather?"; then
    weather_auto="true"
  else
    read -r -p "Enter location (e.g. /Europe/Romania/Bucharest or London; blank to skip): " weather_loc || weather_loc=""
    weather_loc="${weather_loc#"${weather_loc%%[![:space:]]*}"}"
    weather_loc="${weather_loc%"${weather_loc##*[![:space:]]}"}"
  fi
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$cfg_file" "$weather_auto" "$weather_loc" <<'PY'
import json, os, sys
path, auto_s, loc = sys.argv[1], sys.argv[2], sys.argv[3]
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            loaded = json.load(f)
            if isinstance(loaded, dict):
                data = loaded
    except Exception:
        pass
data["weatherAutoLocation"] = (auto_s == "true")
data["weatherLocation"] = loc
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=4)
    f.write("\n")
os.replace(tmp, path)
PY
  elif command -v jq >/dev/null 2>&1; then
    tmp_cfg="$(mktemp "$INSTALL_DIR/.config.XXXXXX")"
    if [[ -f "$cfg_file" ]]; then
      jq --argjson auto "$weather_auto" --arg loc "$weather_loc" \
        '.weatherAutoLocation = $auto | .weatherLocation = $loc' "$cfg_file" >"$tmp_cfg" \
        && mv -f "$tmp_cfg" "$cfg_file" || rm -f "$tmp_cfg"
    else
      jq -n --argjson auto "$weather_auto" --arg loc "$weather_loc" \
        '{weatherAutoLocation: $auto, weatherLocation: $loc}' >"$tmp_cfg" \
        && mv -f "$tmp_cfg" "$cfg_file" || rm -f "$tmp_cfg"
    fi
  elif [[ ! -f "$cfg_file" ]]; then
    esc_loc="${weather_loc//\\/\\\\}"
    esc_loc="${esc_loc//\"/\\\"}"
    printf '{\n    "weatherAutoLocation": %s,\n    "weatherLocation": "%s"\n}\n' "$weather_auto" "$esc_loc" >"$cfg_file"
  fi
fi

if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]] && command -v qs >/dev/null 2>&1; then
  killed=0
  qs -p "$INSTALL_DIR" kill >/dev/null 2>&1 && killed=1 || true
  qs -c quicky kill >/dev/null 2>&1 && killed=1 || true
  if (( RESTART || killed )); then
    (( killed )) && sleep 0.5
    echo "Restarting quicky in the background..."
    (cd "$INSTALL_DIR" && qs -p "$INSTALL_DIR" -d </dev/null >/dev/null 2>&1)
  fi
fi

cat <<EOF

Done. Start the bar from anywhere with:
  quicky                  (foreground, Ctrl+C stops it)
  quicky -d               (background; stop with: quicky kill)
  quicky update           (pull updates, install, and restart in the background)
  quicky log -f           (follow logs)
  quicky screenshot       (frozen region screenshot; modes: region copy full all window edit)
MangoWM autostart & keybinds written to: $mango_quicky
  Super+D (launcher) · Super+Escape (settings) · Super+V (clipboard) · Super+P (power) · Super+Shift+S (screenshot)
(Stop other bars or notification daemons such as noctalia, mako, dunst first, or you get two.)
Settings live in $INSTALL_DIR/config.json and survive re-running this installer.
EOF
if [[ "$installed_bin" == "$HOME/.local/bin/quicky" && ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  echo "Note: add \$HOME/.local/bin to your PATH to run 'quicky' from anywhere."
fi
if (( removed_src )); then
  echo "Note: $SRC was removed; run 'cd' if your shell is still inside it."
fi
