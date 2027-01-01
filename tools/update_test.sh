#!/usr/bin/env bash
# Checks that the game can update itself. Uses a pretend website on this computer.
# Usage: tools/update_test.sh [path to godot]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="$(command -v "${1:-godot}")"; export T; T="$(mktemp -d)/it's \$HOME"; port=8765; export WEB="http://127.0.0.1:$port"
mkdir -p "$T"; mkdir -p "$T"/{web/{good,damaged,elsewhere},copy,keep,home/.local/share/pips-planet,new/PipsPlanet/licences}
for d in copy keep home/.local/share/pips-planet; do echo old > "$T/$d/PipsPlanet"; done
n="$T/new/PipsPlanet"; echo new > "$n/PipsPlanet"; chmod +x "$n/PipsPlanet"; cp tools/linux/install.sh tools/linux/pips-planet.png "$n/"; cp icon.svg "$n/pips-planet.svg"; cp LICENSE "$n/LICENSE.txt"; cp tools/PLAY.txt "$n/README.txt"
tar czf "$T/web/good/PipsPlanet-linux.tar.gz" -C "$T/new" PipsPlanet; echo junk > "$T/web/damaged/PipsPlanet-linux.tar.gz"
sum="$(sha256sum "$T/web/good/PipsPlanet-linux.tar.gz" | cut -d' ' -f1)"
json() { printf '{"tag_name":"v9.0.0","assets":[{"name":"PipsPlanet-linux.tar.gz","digest":"sha256:%s","browser_download_url":"%s"}]}' "$sum" "$2" > "$T/web/$1/latest.json"; }
json good "$WEB/good/PipsPlanet-linux.tar.gz"; json damaged "$WEB/damaged/PipsPlanet-linux.tar.gz"; json elsewhere "$WEB/good/PipsPlanet-linux.tar.gz"
python3 -m http.server $port --bind 127.0.0.1 --directory "$T/web" > /dev/null 2>&1 & server=$!
trap 'kill $server; rm -rf "$T"' EXIT; sleep 1
data="${XDG_DATA_HOME:-$HOME/.local/share}"; mkdir -p "$T/home/.local/share"; if [ -d "$data/godot" ]; then ln -s "$data/godot" "$T/home/.local/share/godot"; fi
env -u XDG_DATA_HOME HOME="$T/home" "$godot" --headless --path . -s tools/update_test.gd
