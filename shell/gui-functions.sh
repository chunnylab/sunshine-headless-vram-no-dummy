# gui-functions.sh — on-demand control of the headless Sunshine desktop stack.
#
# Install:  source this from ~/.bashrc, e.g.
#     [ -f ~/sunshine-headless-vram/shell/gui-functions.sh ] && \
#         . ~/sunshine-headless-vram/shell/gui-functions.sh
#
# These are shell FUNCTIONS, not systemd units — they only exist in an
# interactive shell. In a script, call `systemctl` directly.
#
# Stack:  desktop-xorg  ->  desktop-xfce  ->  desktop-sunshine
# The units are intentionally NOT `systemctl enable`d: the machine boots to a
# headless CLI and the desktop only exists while you are actually streaming.

# Where the Xorg config lives — the health check reads the expected resolution
# out of it rather than hardcoding a value that goes stale.
GUI_XORG_CONF="${GUI_XORG_CONF:-/etc/X11/xorg.conf.d/10-nvidia-headless.conf}"

gui-on() {
  sudo systemctl start desktop-xorg desktop-xfce desktop-sunshine
  echo "waiting for stack to settle..."
  sleep 8
  gui-status
}

gui-off() {
  sudo systemctl stop desktop-xorg   # xfce + sunshine cascade via PartOf=
  echo "GUI down — back to headless CLI"
  systemctl is-active desktop-xorg desktop-xfce desktop-sunshine
}

gui-status() {
  local expected
  expected=$(grep -oP 'Virtual\s+\K[0-9]+\s+[0-9]+' "$GUI_XORG_CONF" 2>/dev/null | tr -s ' ' 'x')
  echo "--- services (active=running) ---"
  systemctl is-active desktop-xorg desktop-xfce desktop-sunshine
  echo "--- resolution (expect ${expected:-see $GUI_XORG_CONF}) ---"
  DISPLAY=:0 xrandr 2>/dev/null | grep -E "Screen|connected" || echo "(Xorg not up or no display)"
  echo "--- Sunshine ports (expect 47984/47989/47990/48010) ---"
  ss -tuln 2>/dev/null | grep -E '4798[49]|47990|48010' || echo "(no sunshine ports yet)"
  echo "--- capture+encoder (expect X11 + h264_nvenc, NOT [software]) ---"
  grep -iE 'Screencasting|Found H.264 encoder|Found HEVC encoder' \
    ~/.config/sunshine/sunshine.log 2>/dev/null | tail -3 || echo "(no sunshine log yet)"
  echo "--- GPU ---"
  nvidia-smi --query-gpu=name,utilization.gpu,memory.used --format=csv,noheader 2>/dev/null
}

gui-log() {
  journalctl -u "desktop-*" -b --no-pager | tail -n "${1:-30}"
}

gui-restart() {
  sudo systemctl restart desktop-sunshine
  echo "sunshine restarted (xorg+xfce untouched)"
}
