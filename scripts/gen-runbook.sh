#!/usr/bin/env bash
# gen-runbook.sh — probe this host and fill in runbook/template.md.
#
#   ./scripts/gen-runbook.sh                    # -> runbook/RUNBOOK.md   (English)
#   ./scripts/gen-runbook.sh --lang th          # -> runbook/RUNBOOK-th.md
#   ./scripts/gen-runbook.sh --redact           # every identifier -> placeholder
#   ./scripts/gen-runbook.sh --out /tmp/rb.md   # somewhere else
#
# The output is gitignored on purpose: it contains your hostname, addresses and
# MAC. To publish one, run with --redact — that is exactly how runbook/example-th.md
# was produced.
#
# Run it with the stack UP (`gui-on`). With the stack down the hardware sections
# are still correct, but the live ones say so rather than guessing.
#
# Deliberately does NOT run `sunshine --version`: any second Sunshine process
# truncates the running service's log. Version comes from dpkg.

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LANG_CODE=en
OUT=""
REDACT=0

while [ $# -gt 0 ]; do
  case "$1" in
    --lang) LANG_CODE="${2:-en}"; shift 2 ;;
    --out)  OUT="${2:-}"; shift 2 ;;
    --redact) REDACT=1; shift ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \?//'; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 1 ;;
  esac
done

case "$LANG_CODE" in
  en) TEMPLATE="$REPO/runbook/template.md";    DEFAULT_OUT="$REPO/runbook/RUNBOOK.md" ;;
  th) TEMPLATE="$REPO/runbook/template-th.md"; DEFAULT_OUT="$REPO/runbook/RUNBOOK-th.md" ;;
  *)  echo "--lang must be en or th" >&2; exit 1 ;;
esac
OUT="${OUT:-$DEFAULT_OUT}"
[ -f "$TEMPLATE" ] || { echo "template not found: $TEMPLATE" >&2; exit 1; }

XORG_CONF="${XORG_CONF:-/etc/X11/xorg.conf.d/10-nvidia-headless.conf}"
SUNSHINE_DIR="${SUNSHINE_DIR:-$HOME/.config/sunshine}"
SUNSHINE_LOG="$SUNSHINE_DIR/sunshine.log"
SUNSHINE_CONF="$SUNSHINE_DIR/sunshine.conf"
NA='(not available — was the stack running?)'

# ── probe ────────────────────────────────────────────────────────────────────
# Every probe falls back to a visible marker rather than an empty cell, so a
# half-filled runbook is obviously half-filled.
p() { local v; v="$("$@" 2>/dev/null)"; [ -n "$v" ] && printf '%s' "$v" || printf '%s' "$NA"; }

export GENERATED_AT="$(date '+%Y-%m-%d %H:%M %Z')"
export HOSTNAME_V="$(hostname)"
export USERNAME_V="$USER"
export USER_UID="$(id -u)"
export OS_NAME="$( (lsb_release -ds 2>/dev/null || grep -oP '(?<=^PRETTY_NAME=").*(?="$)' /etc/os-release) | head -1)"
export KERNEL="$(uname -r)"
export CPU_MODEL="$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')"
export RAM_TOTAL="$(awk '/MemTotal/ {printf "%.1f GB", $2/1048576}' /proc/meminfo)"

export GPU_NAME="$(p nvidia-smi --query-gpu=name --format=csv,noheader)"
export GPU_DRIVER="$(p nvidia-smi --query-gpu=driver_version --format=csv,noheader)"
export GPU_VRAM="$(p nvidia-smi --query-gpu=memory.total --format=csv,noheader)"
GPU_PCI="$(lspci 2>/dev/null | grep -iE 'vga|3d' | grep -i nvidia | awk '{print $1}' | head -1)"
export GPU_BUSID_PCI="${GPU_PCI:-$NA}"
# 01:00.0 -> PCI:1:0:0   (Xorg wants decimal, unpadded)
if [ -n "$GPU_PCI" ]; then
  export GPU_BUSID_XORG="PCI:$((16#${GPU_PCI%%:*})):$((16#$(echo "$GPU_PCI" | cut -d: -f2 | cut -d. -f1))):$(echo "$GPU_PCI" | cut -d. -f2)"
else
  export GPU_BUSID_XORG="$NA"
fi

export XORG_CONF_PATH="$XORG_CONF"
export RES_CONF="$(grep -oP 'Virtual\s+\K[0-9]+\s+[0-9]+' "$XORG_CONF" 2>/dev/null | tr -s ' ' 'x')"
RES_CONF="${RES_CONF:-$NA}"; export RES_CONF
export MODELINE="$(grep -oP '^\s*Modeline\s+\K.*' "$XORG_CONF" 2>/dev/null | head -1)"
MODELINE="${MODELINE:-$NA}"; export MODELINE
export CONNECTED_MONITOR="$(grep -oP 'ConnectedMonitor"\s+"\K[^"]+' "$XORG_CONF" 2>/dev/null)"
CONNECTED_MONITOR="${CONNECTED_MONITOR:-$NA}"; export CONNECTED_MONITOR
export RES_LIVE="$(DISPLAY=:0 xrandr 2>/dev/null | grep -oP '^Screen 0:.*current \K[0-9]+ x [0-9]+' | tr -d ' ')"
RES_LIVE="${RES_LIVE:-$NA}"; export RES_LIVE
export OUTPUT_NAME="$(DISPLAY=:0 xrandr 2>/dev/null | awk '/ connected/ {print $1}' | paste -sd, -)"
OUTPUT_NAME="${OUTPUT_NAME:-$NA}"; export OUTPUT_NAME

export SUNSHINE_VERSION="$(dpkg-query -W -f='${Version}' sunshine 2>/dev/null)"
SUNSHINE_VERSION="${SUNSHINE_VERSION:-$NA}"; export SUNSHINE_VERSION
export CAPTURE="$(grep -oP '^\s*capture\s*=\s*\K\S+' "$SUNSHINE_CONF" 2>/dev/null)"
CAPTURE="${CAPTURE:-(unset — Sunshine default)}"; export CAPTURE
export ENCODER_CONF="$(grep -oP '^\s*encoder\s*=\s*\K\S+' "$SUNSHINE_CONF" 2>/dev/null)"
ENCODER_CONF="${ENCODER_CONF:-(unset — Sunshine default)}"; export ENCODER_CONF

ENC_LINE="$(grep -a 'Found H.264 encoder' "$SUNSHINE_LOG" 2>/dev/null | tail -1)"
case "$ENC_LINE" in
  *nvenc*)              export ENCODER_ACTUAL="${ENC_LINE##*: } — hardware encode ✅" ;;
  *software*|*libx264*) export ENCODER_ACTUAL="${ENC_LINE##*: } — ⚠️ CPU ENCODE, encode libraries missing" ;;
  "")                   export ENCODER_ACTUAL="$NA" ;;
  *)                    export ENCODER_ACTUAL="${ENC_LINE##*: }" ;;
esac

if [ -f "$SUNSHINE_DIR/sunshine_state.json" ]; then
  # count only — the certificates in that file never leave the machine
  export PAIRED_COUNT="$(grep -c '"uuid"' "$SUNSHINE_DIR/sunshine_state.json" 2>/dev/null || echo 0)"
else
  export PAIRED_COUNT="0 (no state file yet)"
fi

export GPU_PROCS="$(nvidia-smi 2>/dev/null | sed -n '/Processes:/,$p' | grep -E 'Xorg|sunshine|No running' || echo "$NA")"
export UNIT_STATES="$(for u in desktop-xorg desktop-xfce desktop-sunshine; do
    printf '%-20s %-10s (at boot: %s)\n' "$u" "$(systemctl is-active $u 2>/dev/null)" "$(systemctl is-enabled $u 2>/dev/null)"
  done)"
export PORTS="$(ss -tuln 2>/dev/null | grep -E '4798[49]|47990|48010' || echo "$NA")"
export AUDIO_UNITS="$(for u in pipewire wireplumber pipewire-pulse; do
    printf '%s=%s ' "$u" "$(systemctl --user is-active $u 2>/dev/null)"; done)"
export LINGER="$(loginctl show-user "$(id -u)" -p Linger --value 2>/dev/null || echo unknown)"

export TAILNET_IP="$(tailscale ip -4 2>/dev/null | head -1)"
TAILNET_IP="${TAILNET_IP:-(no tailnet — using LAN directly)}"; export TAILNET_IP
export LAN_IFACE="$(ip route 2>/dev/null | awk '/^default/ {print $5; exit}')"
LAN_IFACE="${LAN_IFACE:-$NA}"; export LAN_IFACE
export LAN_IP="$(ip -4 -o addr show "${LAN_IFACE}" 2>/dev/null | awk '{print $4}' | head -1)"
LAN_IP="${LAN_IP:-$NA}"; export LAN_IP
export UFW_STATE="$(sudo -n ufw status 2>/dev/null | head -1 || echo '(needs sudo to read)')"

export PKG_TABLE="$(dpkg-query -W -f='${Package}  ${Version}\n' \
    'sunshine' 'xserver-xorg-video-nvidia*' 'libnvidia-encode*' 'libnvidia-decode*' \
    'nvidia-utils*' 'xserver-xorg-core' 'pipewire' 2>/dev/null | sort || echo "$NA")"

if [ -x "$REPO/scripts/healthcheck.sh" ] || [ -f "$REPO/scripts/healthcheck.sh" ]; then
  export HEALTHCHECK="$(bash "$REPO/scripts/healthcheck.sh" 2>&1 | sed 's/\x1b\[[0-9;]*m//g')"
else
  export HEALTHCHECK="$NA"
fi

# ── redact ───────────────────────────────────────────────────────────────────
# Same placeholder vocabulary as the README, so a redacted runbook and the
# committed configs speak the same language.
if [ "$REDACT" = 1 ]; then
  NIC_MAC="$(cat "/sys/class/net/$LAN_IFACE/address" 2>/dev/null)"
  # Other machines on the tailnet show up by name in the health-check output.
  # They are somebody's device names — redact them too, not just this host's.
  mapfile -t PEER_NAMES < <(tailscale status 2>/dev/null | awk 'NF>1 {print $2}' | grep -v '^$')
  redact() {
    local s="$1" i=0 peer
    s="${s//$HOSTNAME_V/YOUR_HOSTNAME}"
    s="${s//$USERNAME_V/YOUR_USER}"
    for peer in "${PEER_NAMES[@]:-}"; do
      [ -z "$peer" ] && continue
      i=$((i+1))
      s="${s//$peer/PEER_$i}"
    done
    [ -n "${NIC_MAC:-}" ] && s="${s//$NIC_MAC/YOUR_NIC_MAC}"
    # tailnet (CGNAT 100.64/10) and RFC1918 addresses, whatever they happen to be
    s="$(printf '%s' "$s" | sed -E 's/\b100\.(6[4-9]|[7-9][0-9]|1[0-2][0-7])\.[0-9]{1,3}\.[0-9]{1,3}\b/YOUR_TAILNET_IP/g')"
    s="$(printf '%s' "$s" | sed -E 's/\b(192\.168|10)\.[0-9]{1,3}\.[0-9]{1,3}(\.[0-9]{1,3})?\b/192.168.1.x/g')"
    s="$(printf '%s' "$s" | sed -E 's/\b172\.(1[6-9]|2[0-9]|3[01])\.[0-9]{1,3}\.[0-9]{1,3}\b/192.168.1.x/g')"
    s="$(printf '%s' "$s" | sed -E 's/\bwlx[0-9a-f]{12}\b/YOUR_USB_WIFI_IFACE/g')"
    printf '%s' "$s"
  }
  for v in HOSTNAME_V USERNAME_V TAILNET_IP LAN_IP LAN_IFACE GPU_PROCS UNIT_STATES \
           PORTS HEALTHCHECK PKG_TABLE UFW_STATE MODELINE ENCODER_ACTUAL; do
    export "$v=$(redact "${!v}")"
  done
fi

# ── render ───────────────────────────────────────────────────────────────────
# python3 rather than sed: probed values are multi-line and full of characters
# sed would treat as syntax. Straight string replacement, no eval, no shell
# expansion of anything the machine reported.
mkdir -p "$(dirname "$OUT")"
python3 - "$TEMPLATE" "$OUT" <<'PY'
import os, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding='utf-8').read()
mapping = {
    'GENERATED_AT','OS_NAME','KERNEL','CPU_MODEL','RAM_TOTAL','GPU_NAME','GPU_DRIVER',
    'GPU_VRAM','GPU_BUSID_PCI','GPU_BUSID_XORG','XORG_CONF_PATH','RES_CONF','RES_LIVE',
    'MODELINE','CONNECTED_MONITOR','OUTPUT_NAME','SUNSHINE_VERSION','CAPTURE',
    'ENCODER_CONF','ENCODER_ACTUAL','PAIRED_COUNT','GPU_PROCS','UNIT_STATES','PORTS',
    'AUDIO_UNITS','LINGER','TAILNET_IP','LAN_IFACE','LAN_IP','UFW_STATE','PKG_TABLE',
    'HEALTHCHECK','USER_UID',
}
for k in mapping:
    text = text.replace('{{%s}}' % k, os.environ.get(k, '(unset)'))
# these two differ between token name and env var name
text = text.replace('{{HOSTNAME}}', os.environ.get('HOSTNAME_V', '(unset)'))
text = text.replace('{{USERNAME}}', os.environ.get('USERNAME_V', '(unset)'))
leftover = [l for l in text.splitlines() if '{{' in l]
open(dst, 'w', encoding='utf-8').write(text)
if leftover:
    print('warning: unreplaced tokens remain:', file=sys.stderr)
    for l in leftover[:5]:
        print('  ' + l.strip(), file=sys.stderr)
PY

if [ ! -s "$OUT" ]; then
  echo "generation failed — $OUT was not written" >&2
  exit 1
fi

echo "wrote $OUT"
[ "$REDACT" = 1 ] && echo "  (redacted — safe to commit as an example)" \
                  || echo "  (contains real identifiers — gitignored, keep it local)"
grep -c 'FILL' "$OUT" | xargs -I{} echo "  {} sections still need your prose (search for FILL)"
