#!/usr/bin/env bash
# healthcheck.sh — verify the headless Sunshine stack is not just "running" but
# actually doing GPU encode into a GPU-backed virtual display.
#
# Exit 0 = all checks pass, 1 = at least one FAIL.
# Run it with the stack up (`gui-on`) — a stopped stack is an expected state,
# not a failure, so the script says so and exits 0.

set -uo pipefail

XORG_CONF="${XORG_CONF:-/etc/X11/xorg.conf.d/10-nvidia-headless.conf}"
SUNSHINE_LOG="${SUNSHINE_LOG:-$HOME/.config/sunshine/sunshine.log}"
FAILED=0

pass() { printf '  \033[32mPASS\033[0m  %s\n' "$1"; }
fail() { printf '  \033[31mFAIL\033[0m  %s\n' "$1"; FAILED=1; }
warn() { printf '  \033[33mWARN\033[0m  %s\n' "$1"; }
hdr()  { printf '\n\033[1m%s\033[0m\n' "$1"; }

hdr "1. systemd units"
for u in desktop-xorg desktop-xfce desktop-sunshine; do
  state=$(systemctl is-active "$u" 2>/dev/null)
  if [ "$state" = active ]; then pass "$u is active"; else fail "$u is $state"; fi
done
if [ "$FAILED" = 1 ]; then
  echo
  echo "Stack is not up. This is the normal idle state — run 'gui-on' to start it,"
  echo "then re-run this script. Skipping the remaining checks."
  exit 0
fi

hdr "2. Virtual display (VRAM-backed, no dummy HDMI plug)"
expected=$(grep -oP 'Virtual\s+\K[0-9]+\s+[0-9]+' "$XORG_CONF" 2>/dev/null | tr -s ' ' 'x')
actual=$(DISPLAY=:0 xrandr 2>/dev/null | grep -oP '^Screen 0:.*current \K[0-9]+ x [0-9]+' | tr -d ' ')
if [ -z "$actual" ]; then
  fail "cannot talk to Xorg on :0"
elif [ "$actual" = "$expected" ]; then
  pass "resolution $actual matches $XORG_CONF"
else
  fail "resolution is $actual but $XORG_CONF asks for $expected"
fi
out=$(DISPLAY=:0 xrandr 2>/dev/null | grep " connected" | awk '{print $1}')
if [ -n "$out" ]; then
  pass "virtual output connected: $out (forced via ConnectedMonitor, no hardware attached)"
else
  fail "no connected output — ConnectedMonitor is not taking effect"
fi

hdr "3. Sunshine listening ports"
for p in 47984 47989 47990 48010; do
  if ss -tuln 2>/dev/null | grep -q ":$p "; then pass "tcp/$p listening"; else fail "tcp/$p not listening"; fi
done

hdr "4. GPU encode (the check that actually matters)"
enc=$(grep -a 'Found H.264 encoder' "$SUNSHINE_LOG" 2>/dev/null | tail -1)
case "$enc" in
  *h264_nvenc*nvenc*) pass "H.264 via NVENC — ${enc##*: }" ;;
  *software*|*libx264*) fail "CPU encode! ${enc##*: } — install libnvidia-encode-<ver> and restart" ;;
  "") warn "no 'Found H.264 encoder' line in $SUNSHINE_LOG yet (start a session)" ;;
  *) warn "unrecognised encoder line: $enc" ;;
esac
if grep -a 'Screencasting with X11' "$SUNSHINE_LOG" >/dev/null 2>&1; then
  pass "capture backend = X11"
else
  warn "no 'Screencasting with X11' in log"
fi

hdr "5. GPU residency (proves VRAM is doing the work)"
if command -v nvidia-smi >/dev/null 2>&1; then
  nvidia-smi --query-gpu=name,driver_version,memory.used,memory.total,utilization.gpu \
             --format=csv,noheader | sed 's/^/  GPU: /'
  procs=$(nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv,noheader 2>/dev/null)
  gprocs=$(nvidia-smi 2>/dev/null | grep -E '(Xorg|sunshine)')
  if printf '%s\n%s' "$procs" "$gprocs" | grep -q sunshine; then
    pass "sunshine holds GPU memory (hardware encode confirmed)"
  else
    fail "sunshine is NOT on the GPU process list — encoding on CPU"
  fi
  if printf '%s' "$gprocs" | grep -q Xorg; then
    pass "Xorg holds GPU memory (framebuffer lives in VRAM)"
  else
    warn "Xorg not on GPU process list"
  fi
else
  fail "nvidia-smi not found"
fi

hdr "6. Audio (PipeWire user session)"
for u in pipewire wireplumber pipewire-pulse; do
  s=$(systemctl --user is-active "$u" 2>/dev/null)
  if [ "$s" = active ]; then pass "user unit $u active"; else warn "user unit $u is $s"; fi
done
[ "$(loginctl show-user "$(id -u)" -p Linger --value 2>/dev/null)" = yes ] \
  && pass "linger enabled (user session survives logout)" \
  || warn "linger disabled — /run/user/$(id -u) may vanish and kill audio"

hdr "7. Reachability"
tsip=$(tailscale ip -4 2>/dev/null | head -1)
if [ -n "$tsip" ]; then
  pass "tailnet IP $tsip — point Moonlight here, never at the DHCP LAN IP"
  # Name and path only. `tailscale status` also prints the owning account's email
  # on every row, and health-check output tends to get pasted into bug reports.
  tailscale status 2>/dev/null | awk '{ printf "  peer: %-24s %s\n", $2, ($5=="-" ? "(idle)" : substr($0, index($0,$5))) }' \
    | grep -viE '^\s*peer:\s*$' | tail -n +2
else
  warn "tailscale not reporting an IP"
fi

echo
[ "$FAILED" = 0 ] && echo "All checks passed." || echo "One or more checks FAILED (see above)."
exit "$FAILED"
