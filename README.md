# Pip's Planet

A 3D game for kids about flying, building and teaching a robot to help. Inspired by Colobot, with a much simpler language. No Colobot code, art or text is used.

```
when bug
  bubble
end

until no crystal
  go to crystal
  grab
  go to ship
  drop
end
```

## Play

Linux, 64-bit. Nothing to install:

```
git clone https://github.com/aott33/pips-planet
cd pips-planet/download
tar xzf PipsPlanet-linux.tar.gz
cd PipsPlanet
./PipsPlanet
```

| Key | Does |
|---|---|
| Arrows or WASD | walk |
| Space | fly |
| E | pick up, put down, talk to Pip, board the ship |
| P | tell Pip what to do |
| F1 | mission |
| Tab | drive Pip yourself |
| F | blow a bubble |
| Right-drag, wheel | look around, zoom |
| Esc | main menu, and back |
| F11 | full screen or window |

Install `speech-dispatcher` to get a "Read it to me" button on the F1 page.

## Change it

Open `project.godot` in Godot 4.4 or newer.

| File | What it holds |
|---|---|
| `missions.gd` | the missions, as plain data. Start here. |
| `lang.gd` | Pip's language |
| `main.gd` | the world, the astronaut and Pip |
| `look.gd` | shapes and textures, all made by code |
| `ui.gd`, `sfx.gd` | screens and sounds |

Build the Linux program (needs the Godot export templates):

```
mkdir -p build && godot --headless --path . --export-release Linux build/PipsPlanet
```

Check that every mission can still be won:

```
godot --headless --path . --import
godot --headless --path . -s tools/play.gd
```

## Credits

Fonts: VT323 and IBM Plex Mono (SIL Open Font License, see `fonts/`). Made with [Godot Engine](https://godotengine.org/license) (MIT).
