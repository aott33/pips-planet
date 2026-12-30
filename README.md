# Pip's Planet

![An astronaut and Pip the robot beside their ship in a red desert](docs/hero.webp)

A 3D game for kids about flying, building and teaching a robot to help. Inspired by Colobot, with a much simpler language. No Colobot code, art or text is used.

## Teach a robot

You do a job by hand once. Then you teach Pip to do it for you, in plain words.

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

![Pip's program open beside the game](docs/code.webp)

Early missions start with the program partly written. Later ones give you a blank page.

## Three planets, six missions

| Red Desert | Moss Valley | Frozen Moon |
|---|---|---|
| ![Pip carrying a hot crystal](docs/pip.webp) | ![Three googly-eyed bugs in front of a radar tower](docs/bugs.webp) | ![The astronaut flying between floating islands](docs/moon.webp) |
| Find the lost ship parts and wake up Pip | Build a radar, and mind the silly bugs | Fly between floating islands |

## Build a radar, get a map

Click anything the radar can see to get its coordinates. Pip can drive to them: `go to 28 52`.

![The radar map with a crystal selected](docs/map.webp)

## Then blast off

![The ship launching from the desert](docs/launch.webp)

![The main menu, a green computer terminal](docs/menu.webp)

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
