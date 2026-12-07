#!/bin/sh
# Hook invoked by `wl-paste --type text|image --watch sh capture.sh <kind> <ram_dir>`.
# Stores the copied payload in tmpfs (RAM only, wiped on reboot) and emits one JSON line.
set -eu

kind="${1:-text}"
dir="${2:-}"
[ -n "$dir" ] || exit 0

# Skip password-manager hints and empty/cleared clipboard states.
case "${CLIPBOARD_STATE:-}" in
  sensitive|nil|clear) exit 0 ;;
esac

mkdir -p -m 700 "$dir"
id="$(date +%s%N 2>/dev/null || date +%s)-$$"
tmp="$dir/.tmp-$kind-$id"
trap 'rm -f "$tmp"' EXIT

if [ "$kind" = "image" ]; then
  # Cap at 16 MiB in RAM; skip larger images rather than saving a truncated file.
  head -c 16777217 > "$tmp" || true
  [ -s "$tmp" ] || exit 0
  bytes="$(wc -c < "$tmp" | tr -d ' ')"
  [ "$bytes" -le 16777216 ] || exit 0

  hex="$(od -An -tx1 -N12 "$tmp" 2>/dev/null | tr -s ' \n' ' ' | sed 's/^ //')"
  mime="" ext=""
  case "$hex" in
    "89 50 4e 47"*) mime="image/png"; ext="png" ;;
    "ff d8 ff"*)    mime="image/jpeg"; ext="jpg" ;;
    "47 49 46 38"*) mime="image/gif"; ext="gif" ;;
    "42 4d"*)       mime="image/bmp"; ext="bmp" ;;
    "52 49 46 46"*"57 45 42 50"*) mime="image/webp"; ext="webp" ;;
    *)
      case "${CLIPBOARD_TYPE:-}" in
        image/png*)  mime="image/png"; ext="png" ;;
        image/jpeg*) mime="image/jpeg"; ext="jpg" ;;
        image/webp*) mime="image/webp"; ext="webp" ;;
        image/gif*)  mime="image/gif"; ext="gif" ;;
        image/bmp*)  mime="image/bmp"; ext="bmp" ;;
        *) exit 0 ;;
      esac
      ;;
  esac

  hash="$(sha256sum "$tmp" | awk '{print $1}')"
  dest="$dir/i-$id.$ext"
  mv "$tmp" "$dest"
  trap - EXIT
  awk -v m="$mime" -v p="$dest" -v h="$hash" -v b="$bytes" 'BEGIN {
    gsub(/\\/, "\\\\", p); gsub(/"/, "\\\"", p);
    printf "{\"kind\":\"image\",\"mime\":\"%s\",\"path\":\"%s\",\"hash\":\"%s\",\"bytes\":%s}\n", m, p, h, b;
  }'
  exit 0
fi

# Text entry (capped at 512 KiB in RAM; skip larger text rather than truncating).
head -c 524289 > "$tmp" || true
[ -s "$tmp" ] || exit 0
bytes="$(wc -c < "$tmp" | tr -d ' ')"
[ "$bytes" -le 524288 ] || exit 0
grep -q '[^[:space:]]' "$tmp" || exit 0

# Ignore bare HTML <img> wrappers emitted alongside image copies in browsers.
case "${CLIPBOARD_TYPE:-}" in
  text/html*) grep -qi '<img[[:space:]]' "$tmp" && exit 0 ;;
esac

hash="$(sha256sum "$tmp" | awk '{print $1}')"
dest="$dir/t-$id.txt"
mv "$tmp" "$dest"
trap - EXIT

awk -v p="$dest" -v h="$hash" -v b="$bytes" '
function jesc(s) {
  gsub(/\\/, "\\\\", s);
  gsub(/"/, "\\\"", s);
  gsub(/\t/, " ", s);
  gsub(/\r/, "", s);
  gsub(/[[:cntrl:]]/, " ", s);
  return s;
}
{
  lines++;
  if (length(prev) < 260) {
    line = length($0) > 320 ? substr($0, 1, 320) : $0;
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", line);
    if (line != "") prev = (prev == "" ? line : prev " " line);
  }
}
END {
  if (lines == 0) lines = 1;
  if (length(prev) > 240) prev = substr(prev, 1, 240);
  printf "{\"kind\":\"text\",\"mime\":\"text/plain;charset=utf-8\",\"path\":\"%s\",\"hash\":\"%s\",\"bytes\":%s,\"lines\":%d,\"preview\":\"%s\"}\n",
    jesc(p), h, b, lines, jesc(prev);
}
' "$dest"
