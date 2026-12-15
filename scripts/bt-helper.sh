#!/usr/bin/env bash
# Bluetooth pairing, authorization agent, and audio-profile connection helper for #quicky.
# Usage:
#   bt-helper.sh connect <MAC>
#   bt-helper.sh disconnect <MAC>
#   bt-helper.sh forget <MAC>
#   bt-helper.sh scan-off

set -euo pipefail

action="${1:-}"
mac="${2:-}"

command -v bluetoothctl >/dev/null 2>&1 || exit 127

valid_mac() {
  [[ "$1" =~ ^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$ ]]
}

run_btctl() {
  if command -v timeout >/dev/null 2>&1; then
    timeout "$1" bluetoothctl
  else
    bluetoothctl
  fi
}

case "$action" in
  scan-off)
    bluetoothctl scan off >/dev/null 2>&1 || true
    ;;

  disconnect)
    valid_mac "$mac" || exit 2
    bluetoothctl disconnect "$mac" >/dev/null 2>&1 || true
    ;;

  forget)
    valid_mac "$mac" || exit 2
    bluetoothctl scan off >/dev/null 2>&1 || true
    bluetoothctl remove "$mac" >/dev/null 2>&1 || true
    ;;

  connect)
    valid_mac "$mac" || exit 2
    # Always stop active HCI inquiry scan first so L2CAP/SDP/A2DP negotiation does not time out.
    bluetoothctl scan off >/dev/null 2>&1 || true

    info_out="$(bluetoothctl info "$mac" 2>/dev/null || true)"
    is_paired=0
    grep -Eq '^[[:space:]]*Paired:[[:space:]]*yes' <<<"$info_out" && is_paired=1

    # Keep a single bluetoothctl session alive with a registered default NoInputNoOutput agent
    # so BlueZ authorizes incoming A2DP/HFP/AVRCP profile requests from headsets instead of dropping after 2-3s.
    if (( ! is_paired )); then
      {
        printf 'agent NoInputNoOutput\n'
        printf 'default-agent\n'
        printf 'scan off\n'
        printf 'pair %s\n' "$mac"
        sleep 4
        printf 'trust %s\n' "$mac"
        sleep 1
        printf 'connect %s\n' "$mac"
        sleep 3
        printf 'quit\n'
      } | run_btctl 22 >/dev/null 2>&1 || true
    else
      {
        printf 'agent NoInputNoOutput\n'
        printf 'default-agent\n'
        printf 'scan off\n'
        printf 'trust %s\n' "$mac"
        printf 'connect %s\n' "$mac"
        sleep 3
        printf 'quit\n'
      } | run_btctl 14 >/dev/null 2>&1 || true
    fi

    # Second-chance retry if SDP audio UUIDs finished registering right after pairing.
    after_info="$(bluetoothctl info "$mac" 2>/dev/null || true)"
    if ! grep -Eq '^[[:space:]]*Connected:[[:space:]]*yes' <<<"$after_info"; then
      sleep 1
      {
        printf 'agent NoInputNoOutput\n'
        printf 'default-agent\n'
        printf 'trust %s\n' "$mac"
        printf 'connect %s\n' "$mac"
        sleep 3
        printf 'quit\n'
      } | run_btctl 12 >/dev/null 2>&1 || true
    fi

    final_info="$(bluetoothctl info "$mac" 2>/dev/null || true)"
    grep -Eq '^[[:space:]]*Connected:[[:space:]]*yes' <<<"$final_info"
    ;;

  *)
    echo "Usage: $0 {connect|disconnect|forget} <MAC> | scan-off" >&2
    exit 2
    ;;
esac
