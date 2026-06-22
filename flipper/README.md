# Flipper Zero BadUSB launcher

These scripts let you kick off the screen-capture exposure assessment from a
Flipper Zero's **BadUSB** app during an authorized physical-access test.

> ⚠️ **Authorized use only.** The Flipper emulates a USB keyboard on whatever
> machine you plug it into. Only use this on a workstation you own or are
> explicitly permitted to test. The launcher runs the **local, defensive**
> scanner (`scripts/screencap_scan.sh`) and writes results locally — it does
> **not** transmit captured data anywhere. See [`../AUTHORIZATION.md`](../AUTHORIZATION.md).

## What it does

1. Flipper acts as a keyboard on your **testing workstation**.
2. It opens a terminal and runs [`run_assessment.sh`](run_assessment.sh).
3. That script runs the FLAG_SECURE scanner against the **connected, authorized
   test device** (USB debugging enabled, adb key already accepted).
4. Results/screenshots land in `scan-output/` for your report.

It does **not** do anything covert: it prints a banner, only drives a device
that has already authorized adb, and stores everything locally.

## Setup

1. Put this repo on the workstation at `~/mobile-screencap-assessment`
   (or set `TOOLKIT_DIR` and edit the path in the `.txt` script).
2. Ensure `adb` is installed and the test device shows as `device` in
   `adb devices`.
3. Copy the matching `.txt` to your Flipper's `SD Card/badusb/` folder:
   - `screencap_scan_linux.txt` — GNOME-style Linux (terminal via `Ctrl+Alt+T`)
   - `screencap_scan_windows.txt` — Windows (PowerShell + WSL/Git Bash)
4. On the Flipper: **Apps → USB → Bad USB**, pick the script, plug into the
   workstation, and run it.

## Tuning

- **Keyboard layout:** set `DUCKY_LANG` to match the target (e.g. `DUCKY_LANG gb`).
- **Terminal hotkey:** `Ctrl+Alt+T` isn't universal; change the open-terminal
  lines for your environment.
- **Timing:** increase `DELAY` values if the terminal is slow to appear.
- **Mode:** the scripts call `... run_assessment.sh check`. Swap `check` for
  `monitor <pkg>`, `enumerate <pkg>`, or `recents`.

## DuckyScript reference (used here)

`REM` comment · `ID` USB descriptor · `DUCKY_LANG` layout · `DELAY <ms>` ·
`STRING <text>` · `ENTER` · `GUI r` · `CTRL-ALT t`.
