#!/usr/bin/env bash
# Builds a signed release APK: tools/build_apk.sh -> build/gonki.apk
# Needs Godot 4.7.2 + export templates, and an Android SDK dir with build-tools/apksigner
# (Ubuntu: apt-get install apksigner adb zipalign -> /usr/lib/android-sdk).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$PWD/keystore/racing.jks"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="racing"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="racing2026"
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Android" build/gonki.apk
ls -la build/gonki.apk
