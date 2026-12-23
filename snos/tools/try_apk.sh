#!/bin/bash
# Runs the game exactly as it is packed in the APK and waits until the map is ready to play.
set -euo pipefail
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
unzip -q "$1" 'assets/*' -d "$dir"
timeout 100 godot --headless --audio-driver Dummy --path "$dir/assets" --quit-after 1500 > "$dir/log" 2>&1 || true
if grep -qE 'SCRIPT ERROR|Failed to load|Parse Error' "$dir/log" || ! grep "ready to play" "$dir/log"; then
	grep -E -A2 'ERROR|error' "$dir/log" | head -30
	echo "SCRIPT ERROR: the packed game does not start"
	exit 1
fi
cp "$(dirname "$0")/check_hud.gd" "$dir/check_hud.gd"
timeout 60 godot --headless --audio-driver Dummy --path "$dir/assets" --script "$dir/check_hud.gd" > "$dir/log" 2>&1 || true
if ! grep "hud: ok" "$dir/log"; then
	grep -E 'ERROR' "$dir/log" | head -10
	exit 1
fi
