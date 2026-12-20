# Nova Raid

An 8-bit arcade shooter written in Odin using `vendor:raylib`. The game builds its sprites, scenery, lettering and sound effects at startup. No external assets are needed.

## Play

- **Browser:** [Play on GitHub Pages](https://skorotkiewicz.github.io/nova-raid/).
- **Desktop:** [Download a release](https://github.com/skorotkiewicz/nova-raid/releases) for Linux x64, macOS (Apple Silicon), or Windows x64. Extract the archive and run `nova-raid` (`nova-raid.exe` on Windows). The Linux binary is built on Ubuntu 24.04 and requires the system X11 runtime (`libx11-6` on Debian/Ubuntu) and an X11 or Xwayland session.

To build and run from source:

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

## Play in a browser

Install Emscripten and put `emcc` on your PATH (on Arch Linux, `source /etc/profile.d/emscripten.sh` after installation). If you need the Odin toolchain, run `just setup` first.

```sh
just doctor
just run-wasm       # open http://127.0.0.1:8080
just run-wasm 9000  # or choose another port
```

`just build-wasm` produces a static site in `build/nova-raid-web/`. Upload the contents to a static host that serves `.wasm` as `application/wasm`. Use HTTP rather than opening `index.html` directly. Scores live in browser `localStorage` per origin (including the port), separately from the desktop score file.

## Development

`just build` creates an optimized native executable under `build/`. `just test` runs the simulation tests without opening a window. `just ci` also checks formatting, lints and builds; `just setup` installs the formatter and compiler if needed.

- `src/app.odin`, `src/encounters.odin`: game simulation and state transitions
- `src/art.odin`, `src/scenery.odin`, `src/logo.odin`, `src/encounter_art.odin`: procedural textures and sprite grids
- `src/ui.odin`: pixel font, menu, playfield and HUD
- `src/audio.odin`, `src/music.odin`: synthesized effects and streaming chiptune sequencer
- `src/scores.odin`, `src/scores_file.odin`: shared leaderboard and desktop score file
- `src/browser.odin`, `web/`: browser callbacks, HTML shell and local storage
- `src/main.odin`: raylib resources, input and rendering loop

## Publishing

```sh
git tag -a v0.1.0 -m "Nova Raid v0.1.0"
git push origin v0.1.0
```
