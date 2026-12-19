#!/bin/bash
# Look-dev render of the hero's room. Needs assets/{kenney,kaykit,chars,fonts} (see ASSETS.md registry).
# usage: [RES=1800x860] ./render.sh <lofi|toy|clay> <out.png> [--frame=room|hud|code] [--tod=night|dusk] [--ss=2] [--frames=8]
D=$(cd "$(dirname "$0")" && pwd)
export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json; unset VK_DRIVER_FILES
st=$1; out=$2; shift 2
cd "$D" && timeout 400 xvfb-run -a -s "-screen 0 2000x1100x24" godot --path . --rendering-driver vulkan --quit-after 600 ${RES:+--resolution $RES} -- --style=$st --out=$out "$@"
