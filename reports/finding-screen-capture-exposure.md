# Finding: Sensitive Screens Are Capturable (Missing FLAG_SECURE)

> Fill in the bracketed fields. Remove guidance text before delivery.

| Field | Value |
|---|---|
| **Finding ID** | [APP-001] |
| **Title** | Sensitive screens can be screenshotted / screen-recorded / appear in recents |
| **Severity** | [Medium] (adjust per CVSS + data sensitivity) |
| **CVSS v3.1** | [e.g. AV:L/AC:L/PR:N/UI:R/S:U/C:H/I:N/A:N → 4.0] |
| **CWE** | CWE-200: Exposure of Sensitive Information to an Unauthorized Actor |
| **Affected component** | [package name] — screens: [Activity/Fragment names] |
| **Affected versions** | [app version / build] |
| **Status** | Open |

## Summary

The application displays sensitive information (e.g. [PII / credentials / OTP /
account balances / health data]) on screens that do **not** set
`WindowManager.LayoutParams.FLAG_SECURE`. As a result, the operating system
permits these screens to be:

- captured via the device screenshot gesture,
- recorded via screen-recording (including malicious accessibility/MediaProjection
  apps the user may have installed),
- rendered as a live thumbnail in the **recents / overview** switcher.

Any of these channels can persist or expose the sensitive data outside the app's
intended protection boundary.

## Impact

[Describe the concrete data at risk and who could see it: e.g. shoulder-surfing,
a malicious screen-recorder with no special privileges, cloud-synced screenshot
folders, the recents thumbnail being visible on a locked-but-displaying device.]

## Affected Screens

| Screen (Activity/Fragment) | Sensitive data shown | FLAG_SECURE | Screenshot evidence |
|---|---|---|---|
| [InsecureActivity] | [SSN, OTP] | ❌ not set | [scan-output/screen-….png] |
| [LoginActivity] | [credentials] | ❌ not set | [...] |

## Steps to Reproduce

1. Install the build under test on a test device you are authorized to use:
   `adb install [app].apk`
2. Navigate to the affected screen ([e.g. account details]).
3. Take a screenshot (`adb exec-out screencap -p > evidence.png`) — note the
   sensitive data is fully captured.
4. Open recents (`adb shell input keyevent KEYCODE_APP_SWITCH`) — note the
   thumbnail shows live sensitive content.
5. Confirm programmatically with the included scanner:
   `scripts/screencap_scan.sh check` → reports `EXPOSED (no FLAG_SECURE)`.

## Evidence

[Embed screenshots from `scan-output/` and/or the `monitor` CSV here. Do not
include real customer data — use test accounts.]

## Remediation

Set `FLAG_SECURE` on every window that renders sensitive data, as early as
possible in the lifecycle (before `setContentView`):

```java
getWindow().setFlags(
    WindowManager.LayoutParams.FLAG_SECURE,
    WindowManager.LayoutParams.FLAG_SECURE);
```

Kotlin:

```kotlin
window.setFlags(
    WindowManager.LayoutParams.FLAG_SECURE,
    WindowManager.LayoutParams.FLAG_SECURE)
```

Guidance:
- Apply to all sensitive Activities (and any Dialogs / separate windows they
  create — `FLAG_SECURE` is per-window).
- Prefer a shared base Activity for sensitive flows so the flag cannot be
  forgotten on new screens.
- Consider also redacting the recents thumbnail explicitly and clearing
  sensitive fields in `onPause()`.
- Re-test with `scripts/screencap_scan.sh` after the fix; the screen should
  report `SECURE` and screenshots should come back blank.

## References

- Android docs — `WindowManager.LayoutParams.FLAG_SECURE`
- OWASP MASVS: MSTG-STORAGE-9 (the app does not prevent sensitive data from
  appearing in screenshots/recents)
- CWE-200
