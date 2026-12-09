#!/usr/bin/env bash
# Fetches a JSON URL using system curl (system OpenSSL/CA certs, redirects, IPv4 fallback).
# Prints the response body to stdout on HTTP 2xx; prints a short error to stderr on failure.
# Usage: fetch-json.sh <url>

set -euo pipefail

url="${1:-}"
[[ -n "$url" ]] || { echo "Missing URL" >&2; exit 2; }

if ! command -v curl >/dev/null 2>&1; then
  echo "curl not installed" >&2
  exit 127
fi

do_fetch() {
  local extra=("$@")
  local out rc=0
  out="$(curl -sS -L --connect-timeout 8 --max-time 15 \
    -A "quicky-shell/1.0" -H "Accept: application/json" \
    "${extra[@]}" -w $'\n%{http_code}' "$url" 2>/dev/null)" || rc=$?
  if (( rc != 0 )); then
    return "$rc"
  fi
  local code="${out##*$'\n'}"
  local body="${out%$'\n'*}"
  if [[ "$code" =~ ^2[0-9][0-9]$ ]]; then
    printf '%s' "$body"
    return 0
  fi
  echo "HTTP ${code:-error}" >&2
  return 200
}

rc=0
do_fetch || rc=$?
if (( rc == 0 )); then
  exit 0
fi

# Retry once over IPv4 if default transport hit a network/TLS/timeout error (broken IPv6, etc.).
if (( rc != 200 )); then
  rc2=0
  do_fetch -4 || rc2=$?
  if (( rc2 == 0 )); then
    exit 0
  fi
  rc="$rc2"
fi

case "$rc" in
  200) exit 1 ;;
  28)  echo "Request timed out" >&2 ;;
  35|51|58|60|77|83) echo "TLS/HTTPS error" >&2 ;;
  *)   echo "Network unavailable" >&2 ;;
esac
exit 1
