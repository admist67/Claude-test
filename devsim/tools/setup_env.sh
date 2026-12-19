#!/usr/bin/env bash
# Fresh cloud container -> the setup ENV.md lists. Idempotent: run from the project root (devsim/).
set -euo pipefail
V=4.8
DL=${TMPDIR:-/tmp}/devsim-setup
mkdir -p "$DL"
apt_get() { DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@" >/dev/null; }

# 1. Godot + Android export templates (GitHub releases)
if ! godot --version 2>/dev/null | grep -q "^$V.stable"; then
  if [ -e /usr/local/bin/godot ] && [ ! -e /usr/local/bin/godot-prev ]; then mv /usr/local/bin/godot /usr/local/bin/godot-prev; fi
  curl -sSL -o "$DL/godot.zip" "https://github.com/godotengine/godot/releases/download/$V-stable/Godot_v$V-stable_linux.x86_64.zip"
  unzip -o -q "$DL/godot.zip" -d "$DL"
  install -m 755 "$DL/Godot_v$V-stable_linux.x86_64" /usr/local/bin/godot
fi
TPL=~/.local/share/godot/export_templates/$V.stable
if [ ! -f "$TPL/android_debug.apk" ]; then
  curl -sSL -o "$DL/tpl.tpz" "https://github.com/godotengine/godot/releases/download/$V-stable/Godot_v$V-stable_export_templates.tpz"
  mkdir -p "$TPL"
  unzip -j -o -q "$DL/tpl.tpz" 'templates/android_*' 'templates/version.txt' -d "$TPL"
  rm -f "$DL/tpl.tpz"
fi

# 2. Android signing tools from Ubuntu (dl.google.com is closed here).
#    Godot 4.8 refuses to export unless these SDK folders exist; only apksigner and adb are used for a debug APK.
if ! command -v apksigner >/dev/null; then
  apt-get update -qq
  apt_get adb apksigner zipalign aapt openjdk-17-jdk-headless
fi
S=/opt/android-sdk
mkdir -p $S/platform-tools $S/build-tools/36.1.0 $S/platforms/android-36 $S/cmdline-tools/latest
ln -sf /usr/bin/adb $S/platform-tools/adb
for t in apksigner zipalign aapt; do ln -sf /usr/bin/$t $S/build-tools/36.1.0/$t; done

# 3. Debug keystore and editor settings (the settings file appears after the first headless editor run)
KS=~/.local/share/godot/keystores/debug.keystore
if [ ! -f "$KS" ]; then
  mkdir -p "$(dirname "$KS")"
  keytool -genkeypair -keystore "$KS" -storepass android -keypass android -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi
ES=~/.config/godot/editor_settings-$V.tres
[ -f "$ES" ] || godot --headless --path . --import >/dev/null 2>&1 || true
set_es() {  # key value
  if grep -q "^$1 = " "$ES"; then sed -i "s#^$1 = .*#$1 = \"$2\"#" "$ES"; else echo "$1 = \"$2\"" >>"$ES"; fi
}
set_es export/android/android_sdk_path "$S"
set_es export/android/java_sdk_path /usr/lib/jvm/java-17-openjdk-amd64
set_es export/android/debug_keystore "$KS"
set_es export/android/debug_keystore_user androiddebugkey
set_es export/android/debug_keystore_pass android

# 4. Linter/formatter, Blender for model scripts and light baking
command -v gdlint >/dev/null || uv tool install -q "gdtoolkit==4.*"
command -v blender >/dev/null || apt_get blender

godot --headless --path . --import >/dev/null 2>&1 || true
echo "setup ok: $(godot --version) · $(gdlint --version | head -1) · $(blender --version 2>/dev/null | head -1)"
