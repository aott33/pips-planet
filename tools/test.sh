#!/usr/bin/env bash
# Plays every mission with the real controls. Fails if one can't be won or a script breaks.
# Usage: tools/test.sh [path to godot]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${1:-godot}"; log=$(mktemp)
"$godot" --headless --path . --import > /dev/null 2>&1 || true
"$godot" --headless --path . -s tools/go_test.gd
"$godot" --headless --path . -s tools/play.gd 2>&1 | tee "$log"
grep -qx 'FAILED 0' "$log"
! grep -q 'SCRIPT ERROR' "$log"
