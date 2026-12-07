#!/usr/bin/env bash
# Floating Islands (Quickshell bar for MangoWM) — installer for Arch-based systems (Arch, CachyOS, ...).
#
# What it does:
#   1. installs every dependency listed in DEPS below (required + optional),
#   2. moves this folder into ~/.config/quickshell/quicky, installs a `quicky` launcher
#      on PATH (/usr/local/bin/quicky), and removes the downloaded source folder,
#   3. cleans up leftovers (old symlink to a dev folder, config of a previous install is kept).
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
#   bash install.sh --desktop       force desktop mode  (skips laptop-only packages: power-profiles-daemon)
#   INSTALL_DIR=/other/path bash install.sh     install somewhere else

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.config/quickshell/quicky}"
BIN_DIR="${BIN_DIR:-/usr/local/bin}"
MARKER=".floating-islands"      # marks a folder created by this installer

# kind | command to look for | package | what it is used for
# kind: req = needed for the bar to work, opt = feature is hidden/inert without it,
#       lap = like opt, but only installed on laptops (skipped on desktops)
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
  "lap|powerprofilesctl|power-profiles-daemon|laptop power profiles (power menu)"
  "opt|nvidia-smi|nvidia-utils|GPU usage badge (NVIDIA)"
  "opt|brightnessctl|brightnessctl|screen brightness badge/menu"
  "opt|upower|upower|laptop battery badge (UPower daemon over DBus)"
  'opt|alacritty|alacritty|default terminal for Terminal=true apps in the launcher (change the `terminal` setting to use another)'
  "opt|notify-send|libnotify|\"Send a test notification\" button (Settings → Notify)"
  "opt|-|bluez|Bluetooth badge/menu (BlueZ daemon over DBus; needs bluetooth.service)"
  "opt|-|noto-fonts|default font (Noto Sans)"
  "opt|fc-list|fontconfig|font list in Settings → Size (hides bitmap and non-Latin fonts)"
)

MODE="install"       # install | check | rebuild
WITH_OPT=1
COPY_FILES=1
KEEP_SRC=0
IS_LAPTOP=""         # "" = auto-detect, 1 = laptop, 0 = desktop
for arg in "$@"; do
  case "$arg" in
    --check) MODE="check" ;;
    --required) WITH_OPT=0 ;;
    --all) WITH_OPT=1 ;;            # kept for old habits: optional packages are the default now
    --deps-only) COPY_FILES=0 ;;
    --keep-source) KEEP_SRC=1 ;;
    --rebuild) MODE="rebuild" ;;
    --laptop) IS_LAPTOP=1 ;;
    --desktop) IS_LAPTOP=0 ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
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

rebuild_quickshell() {
  local pkg tmp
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
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' RETURN
    git clone --depth 1 https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git "$tmp/quickshell"
    (cd "$tmp/quickshell" && makepkg -si --needed)
  fi
}

if [[ "$MODE" == "rebuild" ]]; then
  rebuild_quickshell
  exit 0
fi

have_pkg() { pacman -Qq "$1" >/dev/null 2>&1; }

# Laptop or desktop? A system battery, or a portable DMI chassis type
# (8 portable, 9 laptop, 10 notebook, 14 sub-notebook, 30 tablet, 31 convertible, 32 detachable).
detect_laptop() {
  local ps t
  for ps in /sys/class/power_supply/*; do
    [[ -r "$ps/type" && "$(cat "$ps/type")" == "Battery" ]] || continue
    [[ "$(cat "$ps/scope" 2>/dev/null)" == "Device" ]] && continue   # mouse/headset battery
    return 0
  done
  t="$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || true)"
  case "$t" in 8|9|10|14|30|31|32) return 0 ;; esac
  return 1
}
if [[ -z "$IS_LAPTOP" ]]; then
  if detect_laptop; then IS_LAPTOP=1; else IS_LAPTOP=0; fi
  how="auto-detected"
else
  how="forced"
fi
echo "Machine: $( (( IS_LAPTOP )) && echo laptop || echo desktop ) ($how; override with --laptop / --desktop)"
echo

# ── 1. Dependencies ─────────────────────────────────────────────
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
  elif [[ "$kind" == "lap" ]] && (( ! IS_LAPTOP )); then
    mark="  "                                   # desktop: not needed, not installed
  elif [[ "$pkg" == "-" ]]; then
    mark="!!"; manual+=("$cmd ($desc)")
  elif [[ "$kind" == "req" ]]; then
    mark="!!"; missing_req+=("$pkg")
  else
    mark="--"; missing_opt+=("$pkg")
  fi
  case "$kind" in
    opt) note=' [optional]' ;;
    lap) (( IS_LAPTOP )) && note=' [optional, laptop]' || note=' [skipped: desktop]' ;;
    *) note='' ;;
  esac
  printf '%-4s %-18s %-24s %s%s\n' "$mark" "$cmd" "$pkg" "$desc" "$note"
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
  echo "Optional, not installed: ${missing_opt[*]}  (run without --required to install them)"
fi

if (( ${#to_install[@]} == 0 )); then
  echo "All dependencies are installed."
elif [[ "$MODE" == "check" ]]; then
  echo "Would install: ${to_install[*]}"
else
  echo "Installing: ${to_install[*]}"
  "${PM[@]}" "${to_install[@]}"
fi

# Services the bar needs running.
if [[ "$MODE" == "install" ]] && (( IS_LAPTOP )) && command -v powerprofilesctl >/dev/null 2>&1 \
   && ! systemctl is-enabled --quiet power-profiles-daemon 2>/dev/null; then
  read -r -p "Enable and start power-profiles-daemon now? [y/N] " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then sudo systemctl enable --now power-profiles-daemon; fi
fi
if [[ "$MODE" == "install" ]] && have_pkg bluez \
   && ! systemctl is-enabled --quiet bluetooth 2>/dev/null; then
  read -r -p "Enable and start bluetooth.service now? [y/N] " ans
  if [[ "$ans" =~ ^[Yy]$ ]]; then sudo systemctl enable --now bluetooth; fi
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
    else
      read -r -p "Rebuild quickshell against your current Qt now? [y/N] " ans
      if [[ "$ans" =~ ^[Yy]$ ]]; then rebuild_quickshell; fi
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
if [[ "$SRC" == "$(readlink -f "$INSTALL_DIR" 2>/dev/null || echo "$INSTALL_DIR")" ]]; then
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
    # Previous install of this bar: refresh the files, keep the user's config.json.
    echo "Updating $INSTALL_DIR (config.json is kept)"
    find "$INSTALL_DIR" -mindepth 1 -maxdepth 1 ! -name config.json -exec rm -rf {} +
  else
    echo "Installing to $INSTALL_DIR"
    mkdir -p "$INSTALL_DIR"
  fi

  # Migrate from an older install placed directly in ~/.config/quickshell:
  # Quickshell ignores named configs (`qs -c quicky`) while ~/.config/quickshell/shell.qml exists.
  old_root="$HOME/.config/quickshell"
  real_old="$(readlink -f "$old_root" 2>/dev/null || echo "$old_root")"
  real_dst="$(readlink -f "$INSTALL_DIR" 2>/dev/null || echo "$INSTALL_DIR")"
  real_src="$(readlink -f "$SRC" 2>/dev/null || echo "$SRC")"
  migrating_root=0
  if [[ "$real_dst" != "$real_old" && -e "$old_root/$MARKER" ]]; then
    migrating_root=1
    if [[ ! -e "$INSTALL_DIR/config.json" && -f "$old_root/config.json" ]]; then
      echo "Migrating config.json from $old_root"
      cp "$old_root/config.json" "$INSTALL_DIR/config.json"
    fi
  fi

  tar -C "$SRC" --exclude=./.git --exclude=./.claude --exclude=./config.json -cf - . \
    | tar -C "$INSTALL_DIR" -xf -
  touch "$INSTALL_DIR/$MARKER"

  if (( migrating_root )); then
    echo "Cleaning up old install in $old_root (keeping named configs)"
    while IFS= read -r -d '' entry; do
      real_entry="$(readlink -f "$entry" 2>/dev/null || echo "$entry")"
      [[ "$real_entry" == "$real_dst" || "$real_entry" == "$real_src" ]] && continue
      [[ -d "$entry" && -e "$entry/shell.qml" ]] && continue
      rm -rf "$entry"
    done < <(find "$old_root" -mindepth 1 -maxdepth 1 -print0)
  fi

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
tmp_bin="$(mktemp)"
if [[ "$INSTALL_DIR" == "$HOME/.config/quickshell/quicky" ]]; then
  cat >"$tmp_bin" <<'WRAPPER'
#!/bin/sh
exec qs -p "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/quicky" "$@"
WRAPPER
else
  printf '#!/usr/bin/env bash\nexec qs -p %q "$@"\n' "$INSTALL_DIR" >"$tmp_bin"
fi
installed_bin=""
if [[ -w "$BIN_DIR" ]] || ([[ ! -e "$BIN_DIR" ]] && [[ -w "$(dirname "$BIN_DIR")" ]]); then
  install -Dm755 "$tmp_bin" "$BIN_DIR/quicky"
  installed_bin="$BIN_DIR/quicky"
elif sudo install -Dm755 "$tmp_bin" "$BIN_DIR/quicky" 2>/dev/null; then
  installed_bin="$BIN_DIR/quicky"
else
  install -Dm755 "$tmp_bin" "$HOME/.local/bin/quicky"
  installed_bin="$HOME/.local/bin/quicky"
fi
rm -f "$tmp_bin"
echo "Installed launcher command: $installed_bin"

old_root="$HOME/.config/quickshell"
if [[ "$(readlink -f "$INSTALL_DIR" 2>/dev/null || echo "$INSTALL_DIR")" != "$(readlink -f "$old_root" 2>/dev/null || echo "$old_root")" \
      && -e "$old_root/shell.qml" ]]; then
  echo
  echo "Warning: $old_root/shell.qml exists; Quickshell ignores 'qs -c quicky' while a root shell.qml is present."
  echo "Use 'quicky' (or move/remove $old_root/shell.qml)."
fi

cat <<EOF

Done. Start the bar from anywhere with:
  quicky                  (foreground, Ctrl+C stops it)
  quicky -d               (background; stop with: quicky kill)
  quicky log -f           (follow logs)
  quicky ipc call bar toggleMenu launcher
  quicky ipc call bar toggleMenu settings
To start it with MangoWM, put this in ~/.config/mango/cfg/autostart.conf:
  exec_once = quicky
(Stop other bars or notification daemons such as noctalia, mako, dunst first, or you get two.)
Settings live in $INSTALL_DIR/config.json and survive re-running this installer.
EOF
if [[ "$installed_bin" == "$HOME/.local/bin/quicky" && ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  echo "Note: add \$HOME/.local/bin to your PATH to run 'quicky' from anywhere."
fi
if (( removed_src )); then
  echo "Note: $SRC was removed; run 'cd' if your shell is still inside it."
fi
