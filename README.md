# Nova Raid

An 8-bit arcade shooter written in Odin using `vendor:raylib`. The game builds its sprites, scenery, lettering and sound effects at startup. No external assets are needed.

## Play

```sh
just setup-odin  # only needed if the project toolchain is missing
just run
```

Destroy each formation before it descends to your ship. Dodge pink bolts and catch gold tokens for six seconds of spread fire. Each cleared wave earns 500 bonus points. Your best score lasts until you quit.

| Key | Action |
| --- | --- |
| Space / Enter | Start, resume or retry |
| Left / Right or A / D | Move |
| Space or Z | Hold to fire |
| P | Pause or resume |
| M | Toggle audio |
| F11 | Toggle borderless fullscreen |
| Esc | Pause, return to title, then quit |

## Development

`just build` creates an optimized native executable under `build/`. `just test` runs the simulation tests without opening a window. `just ci` also checks formatting, lints and builds; `just setup` installs the formatter and compiler if needed.

- `src/app.odin`: game simulation and state transitions
- `src/art.odin`, `src/scenery.odin`, `src/logo.odin`: procedural textures and sprite grids
- `src/ui.odin`: pixel font, menu, playfield and HUD
- `src/audio.odin`: synthesized waveforms
- `src/main.odin`: raylib resources, input and rendering loop
