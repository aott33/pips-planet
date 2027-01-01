#!/usr/bin/env bash
# Proves that the Go in this game is real Go: every answer and test program is built with the real compiler.
# Usage: tools/check_go.sh [path to godot]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${1:-godot}"; out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
"$godot" --headless --path . -s tools/export_go.gd -- "$out" > "$out/log" 2>&1 || { cat "$out/log"; exit 1; }
n=0; bad=0
for d in "$out"/p*/; do
  n=$((n+1))
  ( cd "$d" && printf 'module pip\n\ngo 1.22\n' > go.mod && GOFLAGS=-mod=mod go build -o /dev/null . 2>&1 ) || { bad=$((bad+1)); echo "NOT REAL GO: $(cat "$d/main.go")"; }
done
echo "REAL GO: $((n-bad)) of $n programs"
[ "$n" -gt 20 ] && [ "$bad" -eq 0 ]
