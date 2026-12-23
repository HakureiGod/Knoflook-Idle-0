#!/usr/bin/env bash
# Writes the build number into the project, for the start screen and for Android, which only
# installs an update over an older app when its number is higher. Used by GitHub, not by hand.
set -euo pipefail
build="${1:?usage: set_build_number.sh NUMBER}"
[[ "$build" =~ ^[1-9][0-9]*$ ]] || { echo "Not a build number: $build" >&2; exit 1; }
cd "$(dirname "$0")/../game"
sed -i "s|^config/build=.*|config/build=$build|" project.godot
sed -i "s|^version/code=.*|version/code=$build|" export_presets.cfg
grep -qx "config/build=$build" project.godot
grep -qx "version/code=$build" export_presets.cfg
