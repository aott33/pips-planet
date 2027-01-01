#!/usr/bin/env bash
# Builds build/PipsPlanet-linux.tar.gz. Needs Godot 4.4 and its export templates.
# Usage: tools/package.sh [path to godot]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${1:-godot}"; out=build/PipsPlanet
rm -rf build; mkdir -p "$out/licences"
"$godot" --headless --path . --import
"$godot" --headless --path . --export-release Linux "$out/PipsPlanet"
test -x "$out/PipsPlanet"
cp tools/PLAY.txt "$out/README.txt"; cp LICENSE "$out/LICENSE.txt"; cp fonts/LICENSE-* "$out/licences/"
cp tools/linux/install.sh tools/linux/pips-planet.png "$out/"; cp icon.svg "$out/pips-planet.svg"
tar czf build/PipsPlanet-linux.tar.gz -C build PipsPlanet
ls -l build/PipsPlanet-linux.tar.gz
