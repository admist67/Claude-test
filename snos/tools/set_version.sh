#!/usr/bin/env bash
# Stamps the build number: versionCode N, versionName 0.1.N. Usage: tools/set_version.sh N
set -euo pipefail
cd "$(dirname "$0")/.."
N=$1
BASE=$(sed -n 's/^config\/version="\([0-9]*\.[0-9]*\)\..*/\1/p' project.godot)
sed -i "s/^version\/code=.*/version\/code=$N/; s/^version\/name=.*/version\/name=\"$BASE.$N\"/" export_presets.cfg
sed -i "s/^config\/version=.*/config\/version=\"$BASE.$N\"/" project.godot
echo "$BASE.$N"
