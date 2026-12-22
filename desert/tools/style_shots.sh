#!/usr/bin/env bash
# Style frames: tools/style_shots.sh DATA_DIR OUT_DIR WxH "variants" "cams"
set -u
cd "$(dirname "$0")/.."
shot() {
  timeout 240 xvfb-run -a -s "-screen 0 ${3}x24" env -u VK_DRIVER_FILES VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json \
    godot --audio-driver Dummy --quit-after 60 --path . --resolution "$3" res://scenes/style/style_shot.tscn -- \
    --variant "$4" --data "$1" --out "$2/$4_$5.png" --cam "$5" 2>&1 | grep -E 'SHOT|ERROR|error|at:' | head -12
}
for c in $5; do
  for v in $4; do shot "$1" "$2" "$3" "$v" "$c" & done
  wait
done
