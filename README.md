# Pip's Planet

![An astronaut and Pip the robot beside their ship in a red desert](docs/hero.webp)

A 3D game for kids about flying, building and teaching a robot to help. Inspired by Colobot, with a much simpler language. No Colobot code, art or text is used.

## Teach a robot

You do a job by hand once. Then you teach Pip to do it for you, in plain words.

```
when bug
  bubble
end

until no ember
  go to ember
  grab
  go to ship
  drop
end
```

![Pip's program open beside the game](docs/code.webp)

Each part starts with the program partly written. Later missions give you a blank page.

## All the way to real Go

26 missions in four parts. Each is about one main idea. The big ones come in Pip's words first and then again in Go:

| Part | Ideas |
|---|---|
| 1. Pip's words | order, repeat, until, when, teach |
| 2. Bigger ideas | patterns, variables, if and else, comparing, flying |
| 3. Pip learns Go | `goTo(ember)`, `for range 6 { }`, `if { } else { }`, `steps := 6` |
| 4. Real Go | `func`, `return`, lists, `package main`, `go watch()` |

![A Go program beside the game](docs/go.webp)

Pip runs a small part of real Go. Every answer in the game is checked with the actual Go compiler.

![Lighting lamps along a growing path, with the steps variable on screen](docs/lamps.webp)

## Places to go

| Red Desert | Moss Valley | Frozen Moon |
|---|---|---|
| ![Pip carrying a hot ember](docs/pip.webp) | ![Three googly-eyed bugs in front of a radar tower](docs/bugs.webp) | ![The astronaut flying between floating islands](docs/moon.webp) |
| Find the lost ship parts and wake up Pip | Build a radar, and mind the silly bugs | Fly between floating islands |

## Give Pip wings

![Pip flying on wings out of a glowing ring, high above the clouds](docs/fly.webp)

Fly him yourself first. Then find the pattern and let him spiral up the tower alone. Watch the heat: his wings have to cool down between trips.

![Pip flying on wings through rings around a tall rock tower](docs/wings.webp)

## Build a radar, get a map

Click anything the radar can see to get its coordinates. Pip can drive to them: `go to 28 52`.

![The radar map with an ember selected](docs/map.webp)

## Then blast off

![The ship launching from the desert](docs/launch.webp)

![The main menu, a green computer terminal](docs/menu.webp)

## Play

**[Download the latest version](https://github.com/aott33/pips-planet/releases/latest/download/PipsPlanet-linux.tar.gz)** for 64-bit Linux, or paste this into a terminal:

```
curl -fsSL https://aott33.github.io/pips-planet/get.sh | bash
```

That puts it in your applications menu. If you used the download link instead:

```
tar xzf PipsPlanet-linux.tar.gz
cd PipsPlanet
./PipsPlanet
```

To get it in your applications menu with its own icon, click **Add to apps** on the main menu, or run `./install.sh`. Take it out again with `./install.sh --remove`.

When a new version is out, an **Update** button shows up on the main menu. To find out, the game asks GitHub for the newest version number when it starts. It sends nothing about the player.

More help, every word Pip knows, and how to make your own missions: **https://aott33.github.io/pips-planet/**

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
| `lang.gd` | Pip's own words |
| `golang.gd` | Pip's Go |
| `main.gd` | the world, the astronaut and Pip |
| `look.gd` | shapes and textures, all made by code |
| `ui.gd`, `sfx.gd` | screens and sounds |

Play every mission automatically and check they can all be won:

```
tools/test.sh /path/to/godot
```

Check that the Go in the game is real Go (needs Go 1.22 or newer):

```
tools/check_go.sh /path/to/godot
```

Build the Linux program (needs the Godot export templates):

```
tools/package.sh /path/to/godot
```

GitHub does both on every push. Pushing a tag publishes a release:

```
git tag v1.0.0
git push origin v1.0.0
```

Or publish a release on GitHub with a new tag like `v1.0.0`. The game is added to it a few minutes later.

The website is plain HTML in `docs/`.

## Licence and credits

MIT, see [LICENSE](LICENSE).

Fonts: VT323 and IBM Plex Mono (SIL Open Font License, see `fonts/`). Made with [Godot Engine](https://godotengine.org/license) (MIT).
