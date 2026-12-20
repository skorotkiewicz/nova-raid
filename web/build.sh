#!/usr/bin/env bash
set -euo pipefail
odin=$1
source_dir=$2
web_dir=$3
command -v emcc >/dev/null || { echo 'Missing emcc: activate Emscripten first (Arch: source /etc/profile.d/emscripten.sh).' >&2; exit 1; }
raylib="$(dirname "$odin")/vendor/raylib/wasm/libraylib.web.a"
[[ -f "$raylib" ]] || { echo "Missing raylib archive: $raylib" >&2; exit 1; }
if [[ -L "$web_dir" || ( -d "$web_dir" && ! -f "$web_dir/.just-odin" ) ]]; then
    echo 'Refusing to overwrite an unmanaged web directory' >&2
    exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# env.o makes Odin emit plain symbols for the final Emscripten link.
"$odin" build "$source_dir" -target:freestanding_wasm32 -build-mode:obj -no-entry-point \
    -define:RAYLIB_WASM_LIB=env.o -o:size -out:"$tmp/game.o"
emcc "$tmp/game.o" "$raylib" -O2 --no-entry -sUSE_GLFW=3 -sSTACK_SIZE=2MB \
    -sEXPORTED_FUNCTIONS=_web_start,_web_frame,_web_leave \
    --js-library web/storage.js -o "$tmp/game.js"
mkdir -p "$web_dir"
touch "$web_dir/.just-odin"
cp web/index.html "$tmp/game.js" "$tmp/game.wasm" "$web_dir/"
echo "Browser build: $web_dir/index.html"
