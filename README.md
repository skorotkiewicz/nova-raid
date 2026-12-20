# Nova Raid

An 8-bit arcade shooter written in Odin using `vendor:raylib`. The game builds its sprites, scenery, lettering and sound effects at startup. No external assets are needed.

## Play

```sh
just setup-odin  # only needed if the project toolchain is missing
just run
```

Destroy each formation before it descends to your ship. Dodge pink bolts and catch gold tokens for six seconds of spread fire. Each cleared wave earns 500 bonus points.

- Both sides can blast holes in the four bunkers. Cover rebuilds at the start of each wave.
- Shoot a passing saucer for 750 points.
- Fight grid, spear, wings, and zigzag formations, then face the mothership every fifth wave. At half health it drops a token and speeds up its attacks.
- The chiptune soundtrack accelerates as you clear the fleet. Boss waves have their own theme.

Press **H** on the title screen to view the ten highest scores. Runs are recorded on game over, returning to the title, or closing the window. Scores are stored in the user data directory (`$XDG_DATA_HOME/nova-raid/scores.txt`, normally `~/.local/share/nova-raid/scores.txt` on Linux).

| Key | Action |
| --- | --- |
| Space / Enter | Start, resume or retry |
| Left / Right or A / D | Move |
| Space or Z | Hold to fire |
| P | Pause or resume |
| M | Toggle audio |
| H | Show or hide scores on the title screen |
| F11 | Toggle borderless fullscreen |
| Esc | Pause, return to title, then quit |

## Development

`just build` creates an optimized native executable under `build/`. `just test` runs the simulation tests without opening a window. `just ci` also checks formatting, lints and builds; `just setup` installs the formatter and compiler if needed.

- `src/app.odin`, `src/encounters.odin`: game simulation and state transitions
- `src/art.odin`, `src/scenery.odin`, `src/logo.odin`, `src/encounter_art.odin`: procedural textures and sprite grids
- `src/ui.odin`: pixel font, menu, playfield and HUD
- `src/audio.odin`, `src/music.odin`: synthesized effects and streaming chiptune sequencer
- `src/scores.odin`: local leaderboard and persistence
- `src/main.odin`: raylib resources, input and rendering loop
