#!/usr/bin/env bash
# Installs the newest Pip's Planet, or updates it:
#   curl -fsSL https://aott33.github.io/pips-planet/get.sh | bash
# It goes in your own home folder and your applications menu. No password needed.
set -euo pipefail
main() {
  if [ "$(uname -s)" != Linux ] || [ "$(uname -m)" != x86_64 ]; then echo "Sorry, Pip's Planet only runs on 64-bit Intel or AMD Linux." >&2; exit 1; fi
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  echo "Getting Pip's Planet..."
  curl -fL --proto '=https' --progress-bar -o "$tmp/game.tar.gz" https://github.com/aott33/pips-planet/releases/latest/download/PipsPlanet-linux.tar.gz
  tar xzf "$tmp/game.tar.gz" -C "$tmp"
  "$tmp/PipsPlanet/install.sh"
}
main   # last, so half a download does nothing
