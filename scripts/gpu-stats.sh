#!/usr/bin/env bash
# Reads GPU usage, memory (MiB), temperature (°C), and name without waking sleeping dGPUs.
# Supports active NVIDIA GPUs (nvidia-smi) and AMD iGPUs/dGPUs (amdgpu sysfs, zero extra deps).
# On hybrid AMD + NVIDIA laptops, falls back to the active AMD iGPU while NVIDIA is suspended.
#
# Output (single line):
#   <util_pct>,<mem_used_mib>,<mem_total_mib>,<temp_c>,<name>
#   SUSPENDED   (GPU present, all suspended)
#   MISSING     (no supported GPU found)

set -euo pipefail

SYS_DRM="${QUICKY_SYS_DRM:-/sys/class/drm}"
SYS_NV="${QUICKY_SYS_NV:-/sys/bus/pci/drivers/nvidia}"
CACHE_DIR="${XDG_RUNTIME_DIR:-/dev/shm}"

read_file() {
  local f="$1" v=""
  [[ -r "$f" ]] || return 1
  IFS= read -r v <"$f" 2>/dev/null || return 1
  printf '%s' "$v"
}

any_suspended=0

# 1) NVIDIA (only if an NVIDIA PCI device is bound and awake; never wake a suspended dGPU).
nv_susp=0
nv_act=0
nv_present=0
if [[ -d "$SYS_NV" ]]; then
  for d in "$SYS_NV"/0000:* "$SYS_NV"/*/power/runtime_status; do
    [[ -e "$d" ]] && nv_present=1
    if [[ "$d" == */runtime_status ]]; then
      st="$(read_file "$d" || true)"
      [[ "$st" == "suspended" ]] && nv_susp=1
      [[ "$st" == "active" ]] && nv_act=1
    fi
  done
fi

if (( nv_susp && ! nv_act )); then
  any_suspended=1
elif (( nv_present )) && command -v nvidia-smi >/dev/null 2>&1; then
  if out="$(nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,name --format=csv,noheader,nounits 2>/dev/null)"; then
    line="$(printf '%s\n' "$out" | awk 'NF {print; exit}')"
    if [[ -n "$line" ]]; then
      printf '%s\n' "$line"
      exit 0
    fi
  fi
fi

# 2) AMD iGPU / dGPU via amdgpu sysfs (no external tools required).
amd_name_for() {
  local dev="$1"
  local pname=""
  pname="$(read_file "$dev/product_name" || true)"
  if [[ -n "$pname" ]]; then
    printf '%s' "$pname"
    return
  fi

  local slot=""
  if [[ -r "$dev/uevent" ]]; then
    slot="$(awk -F= '$1=="PCI_SLOT_NAME"{print $2; exit}' "$dev/uevent" 2>/dev/null || true)"
  fi
  if [[ -n "$slot" ]]; then
    local safe_slot="${slot//[^A-Za-z0-9._-]/_}"
    local cache_file="$CACHE_DIR/quicky-gpu-name-${UID:-0}-$safe_slot"
    if [[ -r "$cache_file" ]]; then
      local cached=""
      cached="$(read_file "$cache_file" || true)"
      if [[ -n "$cached" ]]; then
        printf '%s' "$cached"
        return
      fi
    fi
    if command -v lspci >/dev/null 2>&1; then
      local raw="" bracket=""
      raw="$(lspci -s "$slot" -d 1002: 2>/dev/null | head -n1 || true)"
      # Extract last [...] or descriptive text after ": "
      bracket="$(printf '%s' "$raw" | sed -nE 's/.*\[([^]]*Radeon[^]]*|[^]]*Vega[^]]*|[^]]*AMD[^]]*)\].*/\1/Ip')"
      if [[ -z "$bracket" ]]; then
        bracket="$(printf '%s' "$raw" | sed -nE 's/^[^:]+:[^:]+: *([^(]*).*/\1/p')"
      fi
      bracket="${bracket#"${bracket%%[![:space:]]*}"}"
      bracket="${bracket%"${bracket##*[![:space:]]*}"}"
      bracket="${bracket//,/ }"
      if [[ -n "$bracket" ]]; then
        [[ "$bracket" != AMD* && "$bracket" != amd* ]] && bracket="AMD $bracket"
        if [[ -w "$CACHE_DIR" ]]; then
          printf '%s\n' "$bracket" >"$cache_file" 2>/dev/null || true
        fi
        printf '%s' "$bracket"
        return
      fi
    fi
  fi
  printf 'AMD Radeon Graphics'
}

amd_temp_for() {
  local dev="$1"
  local h="" lf="" lbl="" inp="" raw=""
  for h in "$dev"/hwmon/hwmon*; do
    [[ -d "$h" ]] || continue
    for lf in "$h"/temp*_label; do
      [[ -r "$lf" ]] || continue
      lbl="$(read_file "$lf" || true)"
      case "${lbl,,}" in
        edge|junction|tctl)
          inp="${lf%_label}_input"
          raw="$(read_file "$inp" || true)"
          if [[ "$raw" =~ ^[0-9]+$ && "$raw" -gt 0 ]]; then
            printf '%d' $(( (raw + 500) / 1000 ))
            return
          fi
          ;;
      esac
    done
    raw="$(read_file "$h/temp1_input" || true)"
    if [[ "$raw" =~ ^[0-9]+$ && "$raw" -gt 0 ]]; then
      printf '%d' $(( (raw + 500) / 1000 ))
      return
    fi
  done
  printf '0'
}

best_line=""
best_priority=0

if [[ -d "$SYS_DRM" ]]; then
  for card in "$SYS_DRM"/card*; do
    base="$(basename "$card")"
    [[ "$base" =~ ^card[0-9]+$ ]] || continue
    dev="$card/device"
    [[ -d "$dev" ]] || continue

    vendor="$(read_file "$dev/vendor" || true)"
    [[ "${vendor,,}" == "0x1002" ]] || continue

    if [[ -L "$dev/driver" ]]; then
      drv="$(basename "$(readlink -f "$dev/driver" 2>/dev/null || true)")"
      [[ "$drv" == "amdgpu" ]] || continue
    elif [[ ! -r "$dev/gpu_busy_percent" && ! -r "$dev/mem_info_vram_total" ]]; then
      continue
    fi

    rst="$(read_file "$dev/power/runtime_status" || true)"
    if [[ "$rst" == "suspended" ]]; then
      any_suspended=1
      continue
    fi

    util="$(read_file "$dev/gpu_busy_percent" || true)"
    [[ "$util" =~ ^[0-9]+$ ]] || util=0
    (( util > 100 )) && util=100

    vram_tot_b="$(read_file "$dev/mem_info_vram_total" || true)"
    [[ "$vram_tot_b" =~ ^[0-9]+$ ]] || vram_tot_b=0
    if (( vram_tot_b > 0 )); then
      mem_used_b="$(read_file "$dev/mem_info_vram_used" || true)"
      mem_tot_b="$vram_tot_b"
    else
      mem_used_b="$(read_file "$dev/mem_info_gtt_used" || true)"
      mem_tot_b="$(read_file "$dev/mem_info_gtt_total" || true)"
    fi
    [[ "$mem_used_b" =~ ^[0-9]+$ ]] || mem_used_b=0
    [[ "$mem_tot_b" =~ ^[0-9]+$ ]] || mem_tot_b=0
    mem_used=$(( mem_used_b >> 20 ))
    mem_tot=$(( mem_tot_b >> 20 ))
    vram_tot=$(( vram_tot_b >> 20 ))

    temp="$(amd_temp_for "$dev")"
    name="$(amd_name_for "$dev")"

    # Prefer an awake discrete AMD GPU (>= 4 GiB dedicated VRAM) over an iGPU when both are active.
    prio=1
    (( vram_tot >= 4096 )) && prio=2
    boot_vga="$(read_file "$dev/boot_vga" || true)"
    [[ "$boot_vga" == "0" && "$vram_tot" -ge 2048 ]] && prio=2

    if (( prio > best_priority )); then
      best_priority=$prio
      best_line="${util}, ${mem_used}, ${mem_tot}, ${temp}, ${name}"
    fi
  done
fi

if [[ -n "$best_line" ]]; then
  printf '%s\n' "$best_line"
elif (( any_suspended )); then
  printf 'SUSPENDED\n'
else
  printf 'MISSING\n'
fi
