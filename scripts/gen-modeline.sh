#!/usr/bin/env bash
# gen-modeline.sh — compute a virtual-display resolution + Modeline for the
# headless NVIDIA config, given the client's native screen size.
#
#   ./scripts/gen-modeline.sh 2360 1640          # iPad 10th gen, 2x integer scale
#   ./scripts/gen-modeline.sh 2360 1640 1.52     # explicit scale factor
#
# Why this exists: NVIDIA rejects a mode whose width is not a multiple of 8
# unless you also pass NoWidthAlignmentCheck, and a hand-rounded width breaks
# the aspect ratio (black bars on the client). This rounds both dimensions to a
# multiple of 8, then asks `cvt -r` for a reduced-blanking Modeline that the
# relaxed ModeValidation will accept.

set -euo pipefail

if [ $# -lt 2 ]; then
  sed -n '2,16p' "$0" | sed 's/^# \?//'
  exit 1
fi

CW="$1"; CH="$2"; SCALE="${3:-2}"

round8() { awk -v v="$1" 'BEGIN{ printf "%d", int((v/8)+0.5)*8 }'; }

W=$(awk -v c="$CW" -v s="$SCALE" 'BEGIN{ printf "%.0f", c/s }')
H=$(awk -v c="$CH" -v s="$SCALE" 'BEGIN{ printf "%.0f", c/s }')
W8=$(round8 "$W"); H8=$(round8 "$H")

echo "Client         : ${CW}x${CH}"
echo "Scale factor   : ${SCALE}x"
echo "Raw host size  : ${W}x${H}"
echo "Rounded to /8  : ${W8}x${H8}"
awk -v cw="$CW" -v ch="$CH" -v w="$W8" -v h="$H8" 'BEGIN{
  printf "Client aspect  : %.4f\nHost aspect    : %.4f  (delta %.4f)\n", cw/ch, w/h, (w/h)-(cw/ch)
}'
echo

if ! command -v cvt >/dev/null 2>&1; then
  echo "cvt not found (apt install x11-xserver-utils) — cannot emit a Modeline." >&2
  exit 1
fi

ML=$(cvt -r "$W8" "$H8" 60 | grep '^Modeline')
echo "Paste into /etc/X11/xorg.conf.d/10-nvidia-headless.conf:"
echo
echo 'Section "Monitor"'
echo '    Identifier     "monitor"'
echo "    ${ML}"
echo '    Option         "DPMS" "false"'
echo 'EndSection'
echo
MODE=$(echo "$ML" | awk '{gsub(/"/,"",$2); print $2}')
echo "...and in the Device / Screen sections:"
echo "    Option         \"MetaModes\" \"DFP-0: ${MODE} +0+0\""
echo "    Modes      \"${MODE}\""
echo "    Virtual     ${W8} ${H8}"
echo
if [ "$W8" != "$W" ] || [ "$H8" != "$H" ]; then
  echo "NOTE: dimensions were rounded, so keep NoWidthAlignmentCheck in ModeValidation."
fi
