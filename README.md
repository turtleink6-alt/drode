# mobile-screencap-assessment

A small, **defensive** toolkit for authorized mobile penetration testing that
answers one question reliably:

> Does this Android app protect its sensitive screens from screenshots, screen
> recording, and the recents/overview thumbnail (i.e. does it set `FLAG_SECURE`)?

It demonstrates the *vulnerability* (and proves the *fix*) — it does **not**
capture data covertly or exfiltrate anything. Every screenshot it takes is
written to a local output directory that you control and review.

> ⚠️ **Authorized use only.** Use this exclusively against apps and devices you
> own or have explicit written permission to test. See [`AUTHORIZATION.md`](AUTHORIZATION.md).

## What's here

```
scripts/screencap_scan.sh   adb-based scanner: FLAG_SECURE detection + screencap
                            confirmation + recents redaction check
demo-app/                   minimal Android app with one INSECURE and one SECURE
                            screen, to validate the scanner (built without Gradle)
reports/                    pentest finding template + full report template
```

## How detection works

For each screen, the scanner collects three independent signals:

1. **Deterministic:** parses `adb shell dumpsys window` for the focused window's
   `FLAG_SECURE` state.
2. **Empirical:** takes a `screencap`; secure surfaces are returned **black** by
   SurfaceFlinger, so a screen that is visibly populated but captures blank is
   protected, and one that captures real content is exposed.
3. **Recents:** opens the overview switcher and captures the thumbnail to confirm
   redaction.

A screen showing sensitive data with **no** `FLAG_SECURE` and a capturable
screenshot is the finding.

## Quick start

```bash
# 0. Have an Android device/emulator connected:
adb devices

# 1. (optional) build + install the demo app to try the tool end-to-end:
ANDROID_HOME=$HOME/android-sdk demo-app/build.sh
adb install -r demo-app/build/screencapdemo.apk
adb shell am start -n com.example.screencapdemo/.InsecureActivity

# 2. one-shot check of the currently focused screen:
scripts/screencap_scan.sh check

# 3. or monitor while you navigate the target app by hand:
scripts/screencap_scan.sh monitor com.example.screencapdemo
# ... drive the app; each new screen is logged to scan-output/*.csv

# 4. inspect the recents thumbnail:
scripts/screencap_scan.sh recents
```

## Interpreting output

- `flag_secure: EXPOSED (no FLAG_SECURE)` + a low `dark_ratio` on a populated
  screen  → **finding** (sensitive screen is capturable).
- `flag_secure: SECURE` + `dark_ratio` near `1.0` → protected; capture blocked.

Then fill in [`reports/finding-screen-capture-exposure.md`](reports/finding-screen-capture-exposure.md)
with the evidence from `scan-output/`.

## The fix (what "remediated" looks like)

```java
getWindow().setFlags(
    WindowManager.LayoutParams.FLAG_SECURE,
    WindowManager.LayoutParams.FLAG_SECURE);
```

The demo app's `SecureActivity` shows exactly this; run the scanner against both
screens to see `EXPOSED` vs `SECURE`.

## Requirements

- `adb` (Android platform-tools) on `PATH`
- `python3` with Pillow (for blank-frame analysis)
- For building the demo app: Android SDK build-tools + a platform (`android.jar`)
  and a JDK. No Gradle required.
