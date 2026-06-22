#!/usr/bin/env bash
#
# Build a minimal debug APK for the demo app using the Android SDK build-tools
# directly (no Gradle). Produces ./build/screencapdemo.apk
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"

: "${ANDROID_HOME:=${ANDROID_SDK_ROOT:-$HOME/android-sdk}}"
PLATFORM="${PLATFORM:-android-34}"
BT_VER="${BT_VER:-34.0.0}"
BT="$ANDROID_HOME/build-tools/$BT_VER"
ANDROID_JAR="$ANDROID_HOME/platforms/$PLATFORM/android.jar"

[[ -d "$BT" ]] || { echo "build-tools $BT_VER not found at $BT" >&2; exit 1; }
[[ -f "$ANDROID_JAR" ]] || { echo "android.jar not found at $ANDROID_JAR" >&2; exit 1; }

BUILD="$HERE/build"
rm -rf "$BUILD"
mkdir -p "$BUILD/classes" "$BUILD/dex"

echo "[1/6] aapt2 link (manifest -> base apk)"
"$BT/aapt2" link \
  -I "$ANDROID_JAR" \
  --manifest "$HERE/AndroidManifest.xml" \
  --min-sdk-version 24 --target-sdk-version 34 \
  -o "$BUILD/base.apk"

echo "[2/6] javac"
javac --release 8 -classpath "$ANDROID_JAR" -d "$BUILD/classes" \
  $(find "$HERE/src" -name '*.java')

echo "[3/6] d8 (class -> dex)"
"$BT/d8" --release --lib "$ANDROID_JAR" --output "$BUILD/dex" \
  $(find "$BUILD/classes" -name '*.class')

echo "[4/6] add classes.dex to apk"
( cd "$BUILD/dex" && zip -q "$BUILD/base.apk" classes.dex )

echo "[5/6] zipalign"
"$BT/zipalign" -f 4 "$BUILD/base.apk" "$BUILD/aligned.apk"

echo "[6/6] sign (debug keystore)"
KS="$HERE/debug.keystore"
if [[ ! -f "$KS" ]]; then
  keytool -genkeypair -keystore "$KS" -alias androiddebugkey \
    -storepass android -keypass android -keyalg RSA -keysize 2048 \
    -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
fi
"$BT/apksigner" sign \
  --ks "$KS" --ks-pass pass:android --key-pass pass:android \
  --out "$BUILD/screencapdemo.apk" "$BUILD/aligned.apk"

echo "OK -> $BUILD/screencapdemo.apk"
