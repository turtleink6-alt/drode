#!/usr/bin/env bash
#
# run_assessment.sh — the command a Flipper Zero BadUSB script invokes on the
# TESTER'S workstation. It is deliberately transparent: it prints a banner,
# runs the local FLAG_SECURE scanner against the connected (authorized) device,
# and writes results to a local directory. It transmits nothing.
#
# Intended flow:
#   1. You have this repo on the workstation (default: ~/mobile-screencap-assessment).
#   2. An authorized test device is connected with USB debugging enabled and the
#      adb RSA key already accepted.
#   3. The Flipper BadUSB script types a one-liner that runs THIS script.
#
set -euo pipefail

TOOLKIT_DIR="${TOOLKIT_DIR:-$HOME/mobile-screencap-assessment}"
MODE="${1:-check}"          # check | monitor | enumerate | recents
PKG="${2:-}"               # optional package for monitor/enumerate

cat <<'BANNER'
=================================================================
 SCREEN-CAPTURE EXPOSURE ASSESSMENT (authorized testing only)
 Launched via Flipper Zero BadUSB. This runs a LOCAL, defensive
 scan and writes screenshots locally for your review. It does not
 transmit any captured data anywhere.
=================================================================
BANNER

if [[ ! -d "$TOOLKIT_DIR" ]]; then
  echo "Toolkit not found at: $TOOLKIT_DIR" >&2
  echo "Set TOOLKIT_DIR or clone the repo there first." >&2
  exit 1
fi

cd "$TOOLKIT_DIR"

# Locate adb (PATH, or common Android SDK locations).
if ! command -v adb >/dev/null 2>&1; then
  for c in "$HOME/android-sdk/platform-tools" "$HOME/Android/Sdk/platform-tools" \
           "$HOME/Library/Android/sdk/platform-tools"; do
    [[ -x "$c/adb" ]] && export PATH="$PATH:$c" && break
  done
fi
command -v adb >/dev/null 2>&1 || { echo "adb not found in PATH" >&2; exit 1; }

echo "Devices:"; adb devices
echo

case "$MODE" in
  check)     ./scripts/screencap_scan.sh check ;;
  monitor)   ./scripts/screencap_scan.sh monitor "$PKG" ;;
  enumerate) ./scripts/screencap_scan.sh enumerate "$PKG" ;;
  recents)   ./scripts/screencap_scan.sh recents ;;
  *)         echo "unknown mode: $MODE" >&2; exit 1 ;;
esac

echo
echo "Done. Evidence written under: $TOOLKIT_DIR/scan-output/"
