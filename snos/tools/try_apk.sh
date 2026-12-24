#!/bin/bash
# Runs the game exactly as it is packed in the APK: starts it plainly into the menu, and, all at the
# same time, goes through the menu into every map until it is ready to play.
set -euo pipefail
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
unzip -q "$1" 'assets/*' -d "$dir"
cp "$(dirname "$0")/check_hud.gd" "$dir/check_hud.gd"
play() { timeout "$1" godot --headless --audio-driver Dummy --path "$dir/assets" "${@:2}" 2>&1 || true; }

maps=$(play 30 --script "$dir/check_hud.gd" | sed -n 's/^map: //p')
if [ -z "$maps" ]; then
	echo "SCRIPT ERROR: the packed game names no maps"
	exit 1
fi
# The plain start gets no script to help it: it must live long enough for the menu to break a house.
(timeout 100 godot --headless --audio-driver Dummy --path "$dir/assets" \
	--fixed-fps 60 --quit-after 2400 > "$dir/menu.log" 2>&1 || echo "SCRIPT ERROR: ended with $?" >> "$dir/menu.log") &
for map in $maps; do
	play 110 --script "$dir/check_hud.gd" -- "$map" > "$dir/$map.log" &
done
wait

bad=0
if ! grep "menu: alive" "$dir/menu.log"; then
	echo "SCRIPT ERROR: the menu does not come to life"
	tail -5 "$dir/menu.log"
	bad=1
fi
for log in "$dir"/*.log; do
	if grep -qE 'SCRIPT ERROR|Failed to load|Failed loading|Parse Error' "$log"; then
		grep -E -A2 'ERROR|Parse Error' "$log" | head -20
		bad=1
	fi
done
for map in $maps; do
	grep "ready to play" "$dir/$map.log" || true
	if ! grep "$map: all in place" "$dir/$map.log"; then
		echo "SCRIPT ERROR: $map cannot be reached from the menu"
		bad=1
	fi
done
exit $bad
