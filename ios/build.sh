#!/bin/bash
# Builds one Xcode project twice at the same time: an unsigned .ipa for a real iPhone
# and a simulator build, which is then launched and photographed.
# DEVICE_ONLY=1 skips the simulator.
# Usage (macOS only): ios/build.sh <project.xcodeproj> <scheme> <output name>
set -euo pipefail
PROJ=$1 SCHEME=$2 NAME=$3
OUT=${OUT:-$PWD/out}; W=$(mktemp -d); mkdir -p "$OUT"

xc() { # <sdk> <destination>
  xcodebuild -project "$PROJ" -scheme "$SCHEME" -configuration Release -sdk "$1" -destination "$2" \
    -derivedDataPath "$W/$1" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= \
    ONLY_ACTIVE_ARCH=NO ARCHS=arm64 build > "$OUT/$1.log" 2>&1
}
app() { find "$W/$1/Build/Products" -maxdepth 2 -name '*.app' | head -1; }

DEV=$(xcrun simctl list devices available | sed -nE 's/^ +iPhone 17 \(([0-9A-F-]{36})\).*/\1/p' | tail -1)
xc iphoneos 'generic/platform=iOS' & A=$!
JOBS=("$A iphoneos")
if [ -z "${DEVICE_ONLY:-}" ]; then xc iphonesimulator 'generic/platform=iOS Simulator' & JOBS+=("$! iphonesimulator"); fi
for J in "${JOBS[@]}"; do
  wait ${J% *} || { echo "${J#* } build failed"; grep -E 'error:' "$OUT/${J#* }.log" | sort -u || tail -40 "$OUT/${J#* }.log"; exit 1; }
done

APP=$(app iphoneos); ID=$(plutil -extract CFBundleIdentifier raw "$APP/Info.plist")
lipo -info "$APP/$(plutil -extract CFBundleExecutable raw "$APP/Info.plist")"
mkdir "$W/Payload" && cp -R "$APP" "$W/Payload/"
(cd "$W" && zip -qry "$OUT/$NAME.ipa" Payload)

[ -z "${DEVICE_ONLY:-}" ] || { ls -la "$OUT"; exit 0; }

echo "$(date +%T) builds done, starting the simulator"
# Booted only now: next to the compilers it slows everything down on a 3-core runner.
xcrun simctl bootstatus "$DEV" -b > /dev/null
echo "$(date +%T) simulator is up"
xcrun simctl install "$DEV" "$(app iphonesimulator)"

# SCREENS lists screens to photograph: the app gets each name in the DEMO variable ("-" = no variable,
# "name:dark" = dark appearance). By default it is just launched once.
FIRST=15
for SCREEN in ${SCREENS:--}; do
  S=${SCREEN%:dark}; SHOT=$NAME; [ "$SCREEN" = - ] || SHOT=$NAME-${SCREEN/:/-}
  xcrun simctl ui "$DEV" appearance "$([ "$S" = "$SCREEN" ] && echo light || echo dark)"
  if [ "$S" = - ]; then unset SIMCTL_CHILD_DEMO; else export SIMCTL_CHILD_DEMO=$S; fi
  PID=$(xcrun simctl launch --terminate-running-process "$DEV" "$ID" | awk '{print $NF}')
  sleep $FIRST; FIRST=12
  xcrun simctl io "$DEV" screenshot "$OUT/$SHOT.png"
  # Simulator apps are ordinary macOS processes: no process means the app crashed.
  kill -0 "$PID" || {
    echo "error: $SHOT crashed in the simulator" | tee "$OUT/crash.log"
    xcrun simctl spawn "$DEV" log show --last 1m --style compact --predicate "processID == $PID" | tail -60
    exit 1
  }
done
ls -la "$OUT"
