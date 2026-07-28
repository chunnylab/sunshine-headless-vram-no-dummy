#!/usr/bin/env bash
# install.sh — lay this repo's configuration onto a host.
#
# It does NOT install packages (see README "Dependencies") and it does NOT
# `systemctl enable` anything: headless-by-default is the design, the desktop
# is started on demand with `gui-on`.
#
# Every file it overwrites is backed up to <file>.bak-<stamp> first.
#
# Usage:  sudo ./scripts/install.sh
#         DRY_RUN=1 ./scripts/install.sh    # print what it would do

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRY_RUN="${DRY_RUN:-0}"
# Passed in so the script works when run under sudo from another account.
TARGET_USER="${TARGET_USER:-${SUDO_USER:-$USER}}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
STAMP="$(date +%Y%m%d-%H%M%S)"

run() {
  if [ "$DRY_RUN" = 1 ]; then printf '  [dry-run] %s\n' "$*"; else "$@"; fi
}

# The committed files carry placeholders instead of this host's real identifiers,
# so the repo can be published. Everything the script can determine for itself is
# substituted on the way in; YOUR_TAILNET_IP is left alone when Tailscale is not
# installed, and the closing message tells you to fill it in.
TARGET_UID="$(id -u "$TARGET_USER")"
TAILNET_IP="$(tailscale ip -4 2>/dev/null | head -1 || true)"

substitute() {  # reads stdin, writes stdout
  sed -e "s/YOUR_USER/$TARGET_USER/g" \
      -e "s/YOUR_HOSTNAME/$(hostname)/g" \
      -e "s#/run/user/1000#/run/user/$TARGET_UID#g" \
      -e "s/user@1000\.service/user@$TARGET_UID.service/g" \
      ${TAILNET_IP:+-e "s/YOUR_TAILNET_IP/$TAILNET_IP/g"}
}

install_file() {  # src dst mode owner
  local src="$1" dst="$2" mode="$3" owner="$4" tmp
  tmp="$(mktemp)"
  substitute < "$src" > "$tmp"
  if [ -e "$dst" ] && cmp -s "$tmp" "$dst"; then
    echo "  unchanged $dst"
    rm -f "$tmp"; return
  fi
  if [ -e "$dst" ]; then
    echo "  backing up existing $dst -> $dst.bak-$STAMP"
    run cp -a "$dst" "$dst.bak-$STAMP"
  fi
  run install -D -m "$mode" -o "${owner%%:*}" -g "${owner##*:}" "$tmp" "$dst"
  rm -f "$tmp"
  echo "  installed $dst"
}

if [ "$DRY_RUN" != 1 ] && [ "$(id -u)" -ne 0 ]; then
  echo "This script writes to /etc — run it with sudo (or DRY_RUN=1 to preview)." >&2
  exit 1
fi

echo "Installing for user '$TARGET_USER' (home: $TARGET_HOME)"

echo
echo "== System configuration =="
install_file "$REPO/etc/X11/xorg.conf.d/10-nvidia-headless.conf" \
             /etc/X11/xorg.conf.d/10-nvidia-headless.conf 644 root:root
install_file "$REPO/etc/X11/Xwrapper.config" \
             /etc/X11/Xwrapper.config 644 root:root
install_file "$REPO/etc/modules-load.d/60-sunshine.conf" \
             /etc/modules-load.d/60-sunshine.conf 644 root:root

echo
echo "== systemd units =="
for u in desktop-xorg desktop-xfce desktop-sunshine; do
  install_file "$REPO/etc/systemd/system/$u.service" \
               "/etc/systemd/system/$u.service" 644 root:root
done
run systemctl daemon-reload
echo "  daemon-reload done (units deliberately left DISABLED — headless by default)"

echo
echo "== Sunshine user configuration =="
# sunshine_state.json and credentials/ are never touched: they hold the web-UI
# password hash and the certificates of already-paired clients.
install_file "$REPO/config/sunshine/sunshine.conf" \
             "$TARGET_HOME/.config/sunshine/sunshine.conf" 644 "$TARGET_USER:$TARGET_USER"
install_file "$REPO/config/sunshine/apps.json" \
             "$TARGET_HOME/.config/sunshine/apps.json" 644 "$TARGET_USER:$TARGET_USER"

echo
echo "== Shell helpers =="
LINE=". $REPO/shell/gui-functions.sh"
BASHRC="$TARGET_HOME/.bashrc"
if grep -qF "gui-functions.sh" "$BASHRC" 2>/dev/null; then
  echo "  $BASHRC already sources gui-functions.sh — left alone"
else
  echo "  appending source line to $BASHRC"
  run bash -c "printf '\n# Headless Sunshine desktop stack helpers (gui-on/off/status/log/restart)\n[ -f %q ] && . %q\n' '$REPO/shell/gui-functions.sh' '$REPO/shell/gui-functions.sh' >> '$BASHRC'"
  run chown "$TARGET_USER:$TARGET_USER" "$BASHRC"
fi

# The desktop stack needs a user session (and PipeWire) that exists before
# anyone logs in graphically.
run loginctl enable-linger "$TARGET_USER"
echo "  linger enabled for $TARGET_USER"

if [ -n "$TAILNET_IP" ]; then
  CSRF_NOTE="Hostname and tailnet IP ($TAILNET_IP) were substituted for you."
else
  CSRF_NOTE="Tailscale was not detected, so YOUR_TAILNET_IP is still literal — replace it."
fi

cat <<EOF

Done.

Next steps:
  1. Edit /etc/X11/xorg.conf.d/10-nvidia-headless.conf:
       - BusID must match YOUR NVIDIA card   (lspci | grep -i nvidia)
       - Modeline / MetaModes / Virtual must match the resolution you want
         (scripts/gen-modeline.sh computes a clean one)
  2. Edit ~/.config/sunshine/sunshine.conf → csrf_allowed_origins.
     $CSRF_NOTE
     The LAN entries are placeholders — replace them with the addresses your
     DHCP lease actually hands out.
  3. source ~/.bashrc  &&  gui-on
  4. ./scripts/healthcheck.sh
  5. Set the web-UI credentials, then pair the client:
       sudo -u $TARGET_USER env HOME=$TARGET_HOME sunshine --creds <user> <password>
EOF
