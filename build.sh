#!/bin/bash
# Build Goku Mail Temp with the plain Android command-line tools (no Gradle).
#
# Requirements: a JDK, and the Android SDK with platform android-34 and
# build-tools 34.0.0. Point at them with JAVA_HOME and ANDROID_SDK if they
# are not in the default locations used below.
set -e
cd "$(dirname "$0")"

if [ -z "${JAVA_HOME:-}" ] || [ ! -x "$JAVA_HOME/bin/java" ]; then
  JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
fi
export JAVA_HOME

ANDROID_SDK="${ANDROID_SDK:-$HOME/android-sdk}"
ANDROID_JAR="$ANDROID_SDK/platforms/android-34/android.jar"
BUILD_TOOLS_DIR="$ANDROID_SDK/build-tools/34.0.0"
if [ ! -d "$BUILD_TOOLS_DIR" ]; then
  BUILD_TOOLS_DIR="$(find "$ANDROID_SDK/build-tools" -mindepth 1 -maxdepth 1 -type d \
    \( -name '34.0.0' -o -name '34.0.*' \) | sort -V | tail -n 1)"
fi
if [ -z "$BUILD_TOOLS_DIR" ] || [ ! -d "$BUILD_TOOLS_DIR" ]; then
  echo "Android build-tools 34.0.0 (or 34.0.x) not found under $ANDROID_SDK/build-tools" >&2
  exit 1
fi
export PATH="$JAVA_HOME/bin:$BUILD_TOOLS_DIR:$PATH"

rm -rf build && mkdir -p build/gen build/classes build/dex
aapt2 compile --dir res -o build/compiled.zip
aapt2 link -o build/base.apk -I "$ANDROID_JAR" --manifest AndroidManifest.xml \
  -R build/compiled.zip --java build/gen --auto-add-overlay -A assets
javac -source 8 -target 8 -encoding UTF-8 -bootclasspath "$ANDROID_JAR" \
  -cp "$ANDROID_JAR" -d build/classes $(find src build/gen -name "*.java")
d8 --output build/dex --lib "$ANDROID_JAR" $(find build/classes -name "*.class")
cp build/base.apk build/app.apk
# classes.dex ALWAYS at the APK root (zip -j); never nested under dex/
zip -q -j build/app.apk build/dex/classes.dex
zipalign -f 4 build/app.apk build/GokuMailTemp-unsigned.apk
echo "BUILD OK: build/GokuMailTemp-unsigned.apk"
echo "Sign it with your own keystore before distributing, e.g.:"
echo "  apksigner sign --ks your.keystore --out GokuMailTemp.apk build/GokuMailTemp-unsigned.apk"
