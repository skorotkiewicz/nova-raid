# taito

An Odin project. Run `just` to list all recipes.

## Everyday commands

- `just run`: debug build and run; extra arguments go to the program
- `just build`: optimized build into `build/`
- `just watch`: rerun on file changes (requires entr)
- `just test`: run @(test) procedures
- `just fmt` / `just lint`: format / strict checks
- `just ci`: fmt-check, lint, test, build

## WebAssembly

- `just run-wasi`: build and run the WASI module (requires wasmtime)
- `just run-wasm`: build and serve the browser module at http://127.0.0.1:8080

## Toolchain

- `just setup`: install missing Odin/OLS into `$ODIN_HOME`
- `just update`: force-update to the selected releases
- Pin versions with `ODIN_VERSION` / `OLS_VERSION` (default: latest)
