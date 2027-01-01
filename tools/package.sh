#!/usr/bin/env bash
# Builds build/PipsPlanet-linux.tar.gz. Needs Godot 4.4 and its export templates.
# Usage: tools/package.sh [path to godot] [version, for releases, like v1.2.0]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${1:-godot}"; out=build/PipsPlanet
rm -rf build; mkdir -p "$out/licences"
if [ -n "${2:-}" ]; then   # the game compares this with the newest release
  cp project.godot build/project.godot.was; trap 'cp build/project.godot.was project.godot' EXIT
  sed -i "s/^config\/name=.*/&\nconfig\/version=\"${2#v}\"/" project.godot
fi
"$godot" --headless --path . --import
"$godot" --headless --path . --export-release Linux "$out/PipsPlanet"
test -x "$out/PipsPlanet"
cp tools/PLAY.txt "$out/README.txt"; cp LICENSE "$out/LICENSE.txt"; cp fonts/LICENSE-* "$out/licences/"
cp tools/linux/install.sh tools/linux/pips-planet.png "$out/"; cp icon.svg "$out/pips-planet.svg"
tar czf build/PipsPlanet-linux.tar.gz -C build PipsPlanet
v="${2:-}"; v="${v#v}"; echo "${v:-dev-$(git rev-parse --short HEAD 2> /dev/null || echo local)}" > build/version.txt   # for the snap
ls -l build/PipsPlanet-linux.tar.gz
