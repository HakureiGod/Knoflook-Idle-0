#!/usr/bin/env bash
# Builds the test web page into builds/web. Needs Godot 4.8 with its export templates.
set -euo pipefail
cd "$(dirname "$0")/.."
build="$(sed -n 's|^config/build=||p' game/project.godot)"
rm -rf builds/web
mkdir -p builds/web
godot --headless --path game --export-release "Web" ../builds/web/index.html
# Godot can report success after a failed export, so check for the files.
for file in index.html index.js index.wasm index.pck; do
	test -s "builds/web/$file" || { echo "The web export made no $file" >&2; exit 1; }
done
python3 tools/finish_web.py builds/web "$build"
