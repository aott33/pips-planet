#!/usr/bin/env bash
# Puts Pip's Planet in your applications menu, with its icon. No password needed:
# everything goes in your own home folder.
#   ./install.sh            install, or update an older copy
#   ./install.sh --remove   take it out again (your progress is kept)
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
app="$data/pips-planet"; menu="$data/applications/pips-planet.desktop"; icons="$data/icons/hicolor"; cmd="$HOME/.local/bin/pips-planet"
refresh() {   # most desktops notice by themselves, this just makes it quicker
  if command -v update-desktop-database > /dev/null; then update-desktop-database -q "$data/applications" || true; fi
  if command -v gtk-update-icon-cache > /dev/null; then gtk-update-icon-cache -q -t -f "$icons" || true; fi
  if [ -d "$icons" ]; then touch "$icons"; fi
}
if [ "${1:-}" = "--remove" ]; then
  rm -f "$menu" "$icons/256x256/apps/pips-planet.png" "$icons/scalable/apps/pips-planet.svg"
  rm -f "$app/PipsPlanet" "$app/install.sh" "$app/pips-planet.png" "$app/pips-planet.svg" "$app/README.txt" "$app/LICENSE.txt"
  if [ "$(readlink "$cmd" || true)" = "$app/PipsPlanet" ]; then rm -f "$cmd"; fi
  rm -rf "$app/licences"; rmdir "$app" 2> /dev/null || true
  refresh; echo "Pip's Planet is out of your applications. Your progress is kept."; exit 0
fi
if [ ! -f "$here/PipsPlanet" ]; then echo "I can't find the game. Keep install.sh in the same folder as PipsPlanet." >&2; exit 1; fi
mkdir -p "$app" "$data/applications" "$icons/256x256/apps" "$icons/scalable/apps"
if [ "$here" != "$(cd "$app" && pwd)" ]; then
  cp "$here/PipsPlanet" "$app/PipsPlanet.new"; chmod 755 "$app/PipsPlanet.new"; mv -f "$app/PipsPlanet.new" "$app/PipsPlanet"   # safe even while an old copy is open
  cp "$here/install.sh" "$here/pips-planet.png" "$here/pips-planet.svg" "$here/README.txt" "$here/LICENSE.txt" "$app/"; cp -r "$here/licences" "$app/"
fi
cp "$app/pips-planet.png" "$icons/256x256/apps/"; cp "$app/pips-planet.svg" "$icons/scalable/apps/"
run="$(printf '%s' "$app/PipsPlanet" | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g')"
cat > "$menu" << END
[Desktop Entry]
Type=Application
Name=Pip's Planet
GenericName=Robot coding game
Comment=Fly, build, and teach a robot to help
Exec="$run"
Icon=pips-planet
Terminal=false
Categories=Game;KidsGame;
Keywords=robot;coding;kids;space;
StartupWMClass=Pip's Planet
END
mkdir -p "$HOME/.local/bin"   # so typing pips-planet starts it too
if [ -L "$cmd" ] || [ ! -e "$cmd" ]; then ln -sfn "$app/PipsPlanet" "$cmd"; fi
refresh
echo "Done! Pip's Planet is in your applications. You can delete the folder you downloaded."
