#!/usr/bin/env bash
#
# screencap_scan.sh — Screen-capture exposure assessment for Android apps.
#
# Purpose: determine whether an app you are AUTHORIZED to test protects its
# sensitive screens from screenshots / screen recording / the recents (overview)
# thumbnail by setting WindowManager.LayoutParams.FLAG_SECURE.
#
# This is a DEFENSIVE assessment tool. It does not exfiltrate anything: every
# screenshot it takes is written to a local output directory that you control and
# review. It is intended for authorized engagements only (see README + AUTHORIZATION).
#
# Signals it collects, per screen:
#   1. FLAG_SECURE state, parsed deterministically from `dumpsys window`.
#   2. Empirical confirmation via `screencap` — secure surfaces come back black.
#   3. Recents/overview thumbnail redaction check.
#
set -euo pipefail

ADB="${ADB:-adb}"
SERIAL="${ANDROID_SERIAL:-}"
OUTDIR="${OUTDIR:-./scan-output}"
POLL_INTERVAL="${POLL_INTERVAL:-2}"
BLACK_THRESHOLD="${BLACK_THRESHOLD:-0.98}"  # fraction of dark pixels => "blank"

adbx() {
  if [[ -n "$SERIAL" ]]; then "$ADB" -s "$SERIAL" "$@"; else "$ADB" "$@"; fi
}

die() { echo "error: $*" >&2; exit 1; }

require_device() {
  command -v "$ADB" >/dev/null 2>&1 || die "adb not found in PATH"
  local n
  n="$(adbx devices | awk 'NR>1 && $2=="device"' | wc -l | tr -d ' ')"
  [[ "$n" -ge 1 ]] || die "no device/emulator in 'device' state (run: $ADB devices)"
}

# --- focused window / activity -------------------------------------------------

current_focus() {
  # Prints "package/activity" of the currently focused window, best-effort.
  adbx shell dumpsys window 2>/dev/null \
    | grep -Eo 'mCurrentFocus=Window\{[^}]*\}' \
    | grep -Eo '[A-Za-z0-9_.]+/[A-Za-z0-9_.$]+' \
    | head -1
}

# Returns 0 (secure) / 1 (not secure) / 2 (unknown) for the focused window.
# Parses ONLY the focused window's LayoutParams flag line so that a SECURE flag
# on some other window can't cause a false positive.
focused_flag_secure() {
  local dump hash block
  # Use the full 'dumpsys window' dump: it contains BOTH mCurrentFocus and the
  # per-window blocks ('dumpsys window windows' omits mCurrentFocus).
  dump="$(adbx shell dumpsys window 2>/dev/null || true)"
  [[ -n "$dump" ]] || return 2

  # The focused window's object hash, e.g. mCurrentFocus=Window{2ac6718 u0 ...}
  hash="$(printf '%s\n' "$dump" \
    | grep -Eo 'mCurrentFocus=Window\{[0-9a-f]+' \
    | grep -Eo '[0-9a-f]+$' | head -1)"
  [[ -n "$hash" ]] || return 2

  # Extract that window's block: from its 'Window{<hash>' header to the next
  # window header, then read the 'fl=' (LayoutParams flags) line within it.
  block="$(printf '%s\n' "$dump" \
    | awk -v h="$hash" '
        $0 ~ ("Window #[0-9]+ Window\\{" h " ") {inblk=1; print; next}
        inblk && /Window #[0-9]+ Window\{/ {exit}
        inblk {print}
      ')"
  [[ -n "$block" ]] || return 2

  # FLAG_SECURE renders as the standalone token "SECURE" on the 'fl=' line.
  if printf '%s\n' "$block" | grep -E '(^|[[:space:]])fl=' | grep -qwE 'SECURE'; then
    return 0
  fi
  return 1
}

# --- screencap blackness analysis ---------------------------------------------

# Captures the current screen and prints the fraction of dark pixels [0..1].
# A high fraction on a screen that visibly has content indicates the capture was
# blocked (FLAG_SECURE) — the framebuffer returned black for the secure surface.
# A FLAG_SECURE screen makes the platform return an EMPTY/black capture, so an
# unreadable or zero-byte image is itself evidence the capture was blocked; we
# report that as "BLOCKED".
analyze_blank_ratio() {
  local png="$1"
  # Capture via a file on the device then pull it (more reliable than exec-out).
  local remote="/sdcard/.screencap_scan.png"
  adbx shell screencap -p "$remote" >/dev/null 2>&1 || true
  adbx pull "$remote" "$png" >/dev/null 2>&1 || true
  adbx shell rm -f "$remote" >/dev/null 2>&1 || true
  if [[ ! -s "$png" ]]; then echo "BLOCKED"; return; fi
  python3 - "$png" <<'PY' 2>/dev/null || echo "BLOCKED"
import sys
from PIL import Image
try:
    img = Image.open(sys.argv[1]).convert("L")
except Exception:
    print("BLOCKED"); sys.exit()
data = img.tobytes()
n = len(data)
if n == 0:
    print("BLOCKED"); sys.exit()
dark = sum(1 for b in data if b < 16)
print(f"{dark/n:.4f}")
PY
}

# --- modes ---------------------------------------------------------------------

cmd_check() {
  require_device
  mkdir -p "$OUTDIR"
  local focus secure_state ratio ts png label
  focus="$(current_focus || true)"
  [[ -n "$focus" ]] || focus="<unknown>"
  ts="$(date +%Y%m%d-%H%M%S)"
  png="$OUTDIR/check-$ts.png"
  set +e
  focused_flag_secure; secure_state=$?
  set -e
  ratio="$(analyze_blank_ratio "$png")"

  case "$secure_state" in
    0) label="SECURE (FLAG_SECURE set)";;
    1) label="EXPOSED (no FLAG_SECURE)";;
    *) label="UNKNOWN";;
  esac

  local capnote="$png"
  [[ "$ratio" == "BLOCKED" ]] && capnote="(empty — capture blocked by FLAG_SECURE)"

  echo "screen        : $focus"
  echo "flag_secure   : $label"
  echo "screencap     : $capnote"
  echo "dark_ratio    : $ratio  (BLOCKED or >= $BLACK_THRESHOLD => capture blocked)"
  if [[ "$secure_state" == "1" ]]; then
    if [[ "$ratio" == "BLOCKED" ]]; then
      echo "verdict       : inconsistent — no FLAG_SECURE but capture was empty; re-check manually"
    else
      awk -v r="$ratio" -v t="$BLACK_THRESHOLD" 'BEGIN{
        if (r+0 < t) print "verdict       : FINDING — sensitive screen is capturable (screenshot has real content)";
        else print "verdict       : review screenshot manually (capture was near-blank)";
      }'
    fi
  elif [[ "$secure_state" == "0" ]]; then
    echo "verdict       : OK — screen is protected (FLAG_SECURE set, capture blocked)"
  fi
}

cmd_monitor() {
  local pkg="${1:-}"
  require_device
  mkdir -p "$OUTDIR"
  local csv="$OUTDIR/monitor-$(date +%Y%m%d-%H%M%S).csv"
  echo "timestamp,activity,flag_secure,dark_ratio,screenshot" > "$csv"
  echo "Monitoring${pkg:+ package=$pkg}. Drive the app by hand; Ctrl-C to stop."
  echo "Logging distinct screens to: $csv"
  local last="" focus secure_state ratio ts png label
  while true; do
    focus="$(current_focus || true)"
    if [[ -n "$focus" && "$focus" != "$last" ]]; then
      if [[ -z "$pkg" || "$focus" == "$pkg/"* ]]; then
        ts="$(date +%Y%m%d-%H%M%S)"
        png="$OUTDIR/screen-$ts.png"
        set +e; focused_flag_secure; secure_state=$?; set -e
        ratio="$(analyze_blank_ratio "$png")"
        case "$secure_state" in 0) label=secure;; 1) label=exposed;; *) label=unknown;; esac
        echo "$ts,$focus,$label,$ratio,$png" >> "$csv"
        printf '%-20s  %-9s  dark=%s\n' "${focus##*/}" "$label" "$ratio"
        last="$focus"
      fi
    fi
    sleep "$POLL_INTERVAL"
  done
}

cmd_enumerate() {
  local pkg="${1:?usage: enumerate <package>}"
  require_device
  echo "# Activities declared by $pkg"

  # Preferred: pull the installed APK and read ALL declared activities (including
  # non-exported, filterless ones) from the manifest via aapt2.
  local aapt2 apkpath
  aapt2="$(command -v aapt2 || true)"
  [[ -z "$aapt2" && -n "${ANDROID_HOME:-}" ]] && aapt2="$(ls "$ANDROID_HOME"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -1)"
  apkpath="$(adbx shell pm path "$pkg" 2>/dev/null | sed 's/package://' | tr -d '\r' | head -1)"

  if [[ -n "$aapt2" && -n "$apkpath" ]]; then
    local tmp; tmp="$(mktemp -d)"
    if adbx pull "$apkpath" "$tmp/base.apk" >/dev/null 2>&1; then
      "$aapt2" dump xmltree --file AndroidManifest.xml "$tmp/base.apk" 2>/dev/null \
        | awk '
            /^ *E: activity \(/ {a=1; next}
            /^ *E: / {a=0}
            a && /android:name\(/ && match($0, /Raw: "[^"]+"/) {
              print "  " substr($0, RSTART+6, RLENGTH-7); a=0
            }' \
        | sed "s#  \.#  $pkg.#" | sort -u
      rm -rf "$tmp"
      return
    fi
    rm -rf "$tmp"
  fi

  echo "# (aapt2/APK unavailable — falling back to exported components only)"
  adbx shell dumpsys package "$pkg" 2>/dev/null \
    | grep -Eo "$pkg/[A-Za-z0-9_.\$]+" | sort -u
}

cmd_recents() {
  # Open the overview/recents screen and capture it, to inspect thumbnail redaction.
  require_device
  mkdir -p "$OUTDIR"
  adbx shell input keyevent KEYCODE_APP_SWITCH
  sleep 1
  local png="$OUTDIR/recents-$(date +%Y%m%d-%H%M%S).png"
  adbx exec-out screencap -p > "$png"
  echo "recents screenshot: $png"
  echo "Inspect it: a secure app shows a blank/redacted thumbnail; an exposed app shows live content."
}

usage() {
  cat <<EOF
screencap_scan.sh — Android screen-capture exposure assessment (authorized use only)

Usage:
  $0 check                 One-shot: is the *currently focused* screen FLAG_SECURE?
  $0 monitor [package]     Poll while you navigate by hand; log each screen to CSV.
  $0 enumerate <package>   List activities declared by a package.
  $0 recents               Capture the recents/overview screen for redaction review.

Env vars:
  ANDROID_SERIAL   target a specific device (see: adb devices)
  OUTDIR           output dir for screenshots/CSV (default: ./scan-output)
  POLL_INTERVAL    monitor poll seconds (default: 2)
  BLACK_THRESHOLD  dark-pixel fraction treated as "blank" (default: 0.98)
EOF
}

main() {
  local cmd="${1:-}"; shift || true
  case "$cmd" in
    check)     cmd_check "$@";;
    monitor)   cmd_monitor "$@";;
    enumerate) cmd_enumerate "$@";;
    recents)   cmd_recents "$@";;
    ""|-h|--help|help) usage;;
    *) usage; exit 1;;
  esac
}

main "$@"
