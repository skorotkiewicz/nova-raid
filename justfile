# Odin project workflow - https://github.com/casey/just
# Setup requires bash, curl, jq, tar, unzip; Linux or macOS.
# macOS requires Xcode Command Line Tools.
# Run `just` to list recipes.
#
# Toolchain (odin, ols, odinfmt) lives in $ODIN_HOME (default: ~/odin-dev).
# Everything the project generates lives in ./build.
# Pin releases with ODIN_VERSION / OLS_VERSION (default: latest).

set shell := ["bash", "-euo", "pipefail", "-c"]
set script-interpreter := ["bash", "-euo", "pipefail"]
set positional-arguments := true

odin_home := env("ODIN_HOME", env("HOME", ".") / "odin-dev")
odin      := odin_home / "odin"
ols       := odin_home / "ols"
odinfmt   := odin_home / "odinfmt"

# Source directory ("src" or "." for the project root).
source := "src"
out    := "build"
name   := file_name(justfile_directory())

binary      := out / name
wasi_binary := out / (name + "-wasi.wasm")
web_binary  := out / (name + "-web.wasm")
web_dir     := out / "web"

odin_version := env("ODIN_VERSION", "latest")
ols_version  := env("OLS_VERSION", "latest")

odin_api := (
    "https://api.github.com/repos/odin-lang/Odin/releases/" +
    (if odin_version == "latest" { "latest" } else { "tags/" + odin_version })
)

ols_api := (
    "https://api.github.com/repos/DanielGavin/ols/releases/" +
    (if ols_version == "latest" { "latest" } else { "tags/" + ols_version })
)

alias b := build
alias r := run
alias t := test
alias f := fmt
alias w := watch

[private]
default:
    @just --justfile "{{justfile()}}" --list --unsorted

# --- toolchain --------------------------------------------------------------

# Install Odin or OLS; stage downloads and restore old files on failure.
[private]
[script]
install-tool tool force="false":
    home="{{odin_home}}"
    if [[ "{{tool}}" == odin ]]; then
        if [[ "{{force}}" != true && -x "$home/odin" && -d "$home/core" ]]; then
            installed="$("$home/odin" version 2>/dev/null || true)"
            if [[ "{{odin_version}}" == latest || "$installed" == *"{{odin_version}}"* ]]; then
                printf '%s\n' "$installed"
                exit 0
            fi
        fi
        api='{{odin_api}}'
        format=tar
    else
        if [[ "{{force}}" != true && -x "$home/ols" && -x "$home/odinfmt" && -d "$home/builtin" ]]; then
            stamp="$(cat "$home/.ols-version" 2>/dev/null || true)"
            if [[ "{{ols_version}}" == latest || "$stamp" == "{{ols_version}}" ]]; then
                echo 'OLS and odinfmt already installed'
                exit 0
            fi
        fi
        api='{{ols_api}}'
        format=unzip
    fi

    for cmd in curl jq "$format"; do
        command -v "$cmd" >/dev/null || { echo "Missing: $cmd" >&2; exit 1; }
    done
    case "$(uname -s)-$(uname -m)" in
        Linux-x86_64)  odin_platform=linux-amd64; ols_platform=x86_64-unknown-linux-gnu ;;
        Linux-aarch64) odin_platform=linux-arm64; ols_platform=arm64-unknown-linux-gnu ;;
        Darwin-arm64)  odin_platform=macos-arm64; ols_platform=arm64-darwin ;;
        *) echo "Unsupported platform: $(uname -sm)" >&2; exit 1 ;;
    esac
    release="$(curl -fsSL --retry 3 "$api")"
    tag="$(jq -er '.tag_name' <<< "$release")"
    if [[ "{{tool}}" == odin ]]; then
        asset="odin-$odin_platform-$tag.tar.gz"
    else
        asset="ols-$ols_platform.zip"
    fi
    url="$(jq -er --arg a "$asset" '.assets[] | select(.name == $a) | .browser_download_url' <<< "$release")"

    mkdir -p "$(dirname "$home")"
    tmp="$(mktemp -d "$(dirname "$home")/.{{tool}}-stage.XXXXXXXX")"
    swapped=""
    cleanup() {
        status=$?
        trap - EXIT
        if (( status != 0 )); then
            if [[ "{{tool}}" == odin ]]; then
                if [[ -d "$tmp/previous" ]]; then
                    rm -rf "$home"
                    mv "$tmp/previous" "$home"
                elif [[ "$swapped" == odin ]]; then
                    rm -rf "$home"
                fi
            else
                for entry in $swapped; do
                    rm -rf "$home/$entry"
                    [[ ! -e "$tmp/previous/$entry" ]] || mv "$tmp/previous/$entry" "$home/$entry"
                done
            fi
        fi
        rm -rf "$tmp"
        exit "$status"
    }
    trap cleanup EXIT
    curl -fL --retry 3 "$url" -o "$tmp/archive"
    mkdir "$tmp/unpack"

    if [[ "{{tool}}" == odin ]]; then
        tar -xzf "$tmp/archive" --strip-components=1 -C "$tmp/unpack"
        [[ -x "$tmp/unpack/odin" && -d "$tmp/unpack/core" ]] || { echo 'Invalid Odin archive' >&2; exit 1; }
        if [[ -d "$home" ]]; then
            shopt -s nullglob dotglob
            for entry in "$home"/*; do
                case "${entry##*/}" in odin|core|base|vendor|shared) continue ;; esac
                cp -R "$entry" "$tmp/unpack/"
            done
            mv "$home" "$tmp/previous"
        fi
        mv "$tmp/unpack" "$home"
        swapped=odin
        "$home/odin" version
    else
        unzip -q "$tmp/archive" -d "$tmp/unpack"
        [[ -f "$tmp/unpack/ols-$ols_platform" && -f "$tmp/unpack/odinfmt-$ols_platform" && -d "$tmp/unpack/builtin" ]] || {
            echo 'Invalid OLS archive' >&2; exit 1;
        }
        mkdir -p "$home"
        mkdir "$tmp/next" "$tmp/previous"
        install -m 755 "$tmp/unpack/ols-$ols_platform" "$tmp/next/ols"
        install -m 755 "$tmp/unpack/odinfmt-$ols_platform" "$tmp/next/odinfmt"
        cp -R "$tmp/unpack/builtin" "$tmp/next/"
        printf '%s\n' "$tag" > "$tmp/next/.ols-version"
        for entry in ols odinfmt builtin .ols-version; do
            [[ ! -e "$home/$entry" ]] || mv "$home/$entry" "$tmp/previous/$entry"
            swapped="$swapped $entry"
            mv "$tmp/next/$entry" "$home/$entry"
        done
        echo 'OLS and odinfmt installed'
    fi

# Install Odin if missing; reinstall on `just setup-odin true`.
[group('toolchain')]
setup-odin force="false": (install-tool "odin" force)

# Install OLS, odinfmt, and builtin symbols if missing.
[group('toolchain')]
setup-ols force="false": (install-tool "ols" force)

# Install whatever is missing.
[group('toolchain')]
setup: setup-odin setup-ols

# Force-download the selected releases (latest by default).
[group('toolchain')]
update: (setup-odin "true") (setup-ols "true")

# Show the installed toolchain.
[group('toolchain')]
info:
    "{{odin}}" version
    "{{odin}}" report
    @printf 'OLS:     %s\nodinfmt: %s\n' '{{ols}}' '{{odinfmt}}'

# --- project ----------------------------------------------------------------

# Initialize a project without overwriting existing files.
[group('project')]
[script]
init: setup
    ok() { if [[ -t 1 ]]; then printf '\033[32m%s\033[0m\n' "$*"; else printf '%s\n' "$*"; fi; }
    write() {
        if [[ -e "$1" || -L "$1" ]]; then return; fi
        cat > "$1"
        ok "Created $1"
    }
    mkdir -p "{{source}}"
    if ! compgen -G "{{source}}/*.odin" > /dev/null; then
        write "{{source}}/main.odin" <<'EOF'
    package main

    import "core:fmt"

    main :: proc() {
    	fmt.println(greeting())
    }
    EOF
        write "{{source}}/app.odin" <<'EOF'
    package main

    greeting :: proc() -> string {
    	return "Hello, Odin!"
    }
    EOF
        write "{{source}}/app_test.odin" <<'EOF'
    #+test
    package main

    import "core:testing"

    @(test)
    test_greeting :: proc(t: ^testing.T) {
    	testing.expect_value(t, greeting(), "Hello, Odin!")
    }
    EOF
    fi

    write ols.json <<'EOF'
    {
      "$schema": "https://raw.githubusercontent.com/DanielGavin/ols/master/misc/ols.schema.json",
      "odin_command": "{{odin}}",
      "enable_document_symbols": true,
      "enable_hover": true,
      "enable_snippets": true,
      "profile": "default",
      "profiles": [{"name": "default", "checker_path": ["{{source}}"]}]
    }
    EOF

    write odinfmt.json <<'EOF'
    {
      "$schema": "https://raw.githubusercontent.com/DanielGavin/ols/master/misc/odinfmt.schema.json",
      "character_width": 100,
      "tabs": true,
      "tabs_width": 4,
      "newline_limit": 2,
      "newline_style": "LF",
      "sort_imports": true
    }
    EOF

    write .editorconfig <<'EOF'
    root = true

    [*]
    charset = utf-8
    end_of_line = lf
    insert_final_newline = true
    trim_trailing_whitespace = true

    [*.odin]
    indent_style = tab
    indent_size = 4
    tab_width = 4
    EOF

    write .gitattributes <<'EOF'
    * text=auto
    *.odin text eol=lf
    *.json text eol=lf
    *.wasm binary
    EOF

    touch .gitignore
    grep -Fxq '/{{out}}/' .gitignore || printf '/%s/\n' '{{out}}' >> .gitignore

    write README.md <<'EOF'
    # {{name}}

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
    EOF

    # if command -v git >/dev/null && ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    if command -v git >/dev/null && [[ ! -e .git ]]; then
        git init -q
    fi
    ok "Project initialized"

# # Uninstall Odin, OLS, and odinfmt safely.
# [group('toolchain')]
# [script]
# uninstall-toolchain:
#     home="{{odin_home}}"
#
#     if [[ ! -e "$home" && ! -L "$home" ]]; then
#         echo 'Toolchain is already absent.'
#         exit 0
#     fi
#
#     [[ -d "$home" && ! -L "$home" ]] || {
#         echo "Unsafe toolchain path: $home" >&2
#         exit 1
#     }
#
#     target="$(cd -P -- "$home" && pwd -P)"
#     user_home="$(cd -P -- "$HOME" && pwd -P)"
#     project="$(pwd -P)"
#
#     if [[ "$target" == / ||
#           "$target" == "$user_home" ||
#           "$target" == "$project" ||
#           "$user_home" == "$target/"* ||
#           "$project" == "$target/"* ||
#           "$target" == */.git ||
#           "$target" == */.git/* ]]; then
#         echo "Unsafe ODIN_HOME: $target" >&2
#         exit 1
#     fi
#
#     if [[ ! -x "$home/odin" && ! -x "$home/ols" &&
#           ! -x "$home/odinfmt" && ! -d "$home/core" &&
#           ! -d "$home/builtin" ]]; then
#         echo "Not recognized as an Odin toolchain: $target" >&2
#         exit 1
#     fi
#
#     printf 'Remove toolchain (%s)? [y/N] ' "$target"
#     read -r answer
#     [[ "$answer" == [yY] ]] || { echo 'Cancelled'; exit 0; }
#
#     rm -rf -- "$home"
#     echo 'Toolchain uninstalled.'
#

# Remove scaffold files; preserve toolchain and Git history.
[group('project')]
[script]
clean:
    src="{{source}}"
    case "$src" in ""|/*|..|../*|*/..|*/../*) echo "Unsafe source path: $src" >&2; exit 1 ;; esac

    printf 'Delete source (%s), scaffold files, and %s/? [y/N] ' "$src" '{{out}}'
    read -r answer
    [[ "$answer" == [yY] ]] || { echo 'Cancelled'; exit 0; }

    if [[ "$src" == . || "$src" == ./ ]]; then
        rm -f -- main.odin app.odin app_test.odin
    else
        rm -rf -- "$src"
    fi

    rm -rf -- "{{out}}"
    rm -f -- ols.json odinfmt.json .editorconfig .gitattributes README.md
    echo 'Cleaned scaffold; preserved toolchain, justfile, .git and .gitignore.'

# Uninstall Odin, OLS, and odinfmt.
[group('toolchain')]
[script]
uninstall-toolchain:
    home="{{odin_home}}"
    case "$home" in ""|/|.|..|../*|*/../*|*/..|"${HOME:-}") echo "Unsafe ODIN_HOME: $home" >&2; exit 1 ;; esac

    printf 'Remove toolchain (%s)? [y/N] ' "$home"
    read -r answer
    [[ "$answer" == [yY] ]] || { echo 'Cancelled'; exit 0; }

    rm -rf -- "$home"
    echo 'Toolchain uninstalled.'


# --- build ------------------------------------------------------------------

# Shared build driver: output path plus any `odin build` flags.
[private]
compile output *flags:
    @test -x "{{odin}}" || { echo "Odin is not installed; run: just setup" >&2; exit 1; }
    @mkdir -p "{{out}}"
    "{{odin}}" build "{{source}}" -out:"{{output}}" {{flags}}

# Optimized executable.
[group('build')]
build: (compile binary "-o:speed")

# Executable with debug symbols and no optimization.
[group('build')]
build-debug: (compile binary "-debug" "-o:none")

# Executable optimized for size.
[group('build')]
build-size: (compile binary "-o:size")

# Executable tuned for the host CPU.
[group('build')]
build-native: (compile binary "-o:aggressive" "-microarch:native")

# Release executable: optimized, no bounds checks or asserts.
[group('build')]
build-release: (compile binary "-o:speed" "-no-bounds-check" "-disable-assert")

# WASI module (wasm32).
[group('build')]
build-wasi: (compile wasi_binary "-target:wasi_wasm32" "-o:size")

# Browser module (wasm32, Odin JS runtime).
[group('build')]
build-wasm: (compile web_binary "-target:js_wasm32" "-o:size")

# --- run --------------------------------------------------------------------

# Compile in debug mode and run; extra arguments go to the program.
[group('run')]
run *args:
    "{{odin}}" run "{{source}}" -debug -- "$@"

# Build the optimized executable, then run it with program arguments.
[group('run')]
exec *args: build
    "./{{binary}}" "$@"

# Build and run the WASI module with Wasmtime (cwd is preopened).
[group('run')]
run-wasi *args: build-wasi
    @command -v wasmtime >/dev/null || { echo "Missing wasmtime" >&2; exit 1; }
    wasmtime run --dir=. "./{{wasi_binary}}" "$@"

# Build the browser module and serve it at http://127.0.0.1:PORT.
[group('run')]
[script]
run-wasm port="8080": build-wasm
    command -v python3 >/dev/null || { echo "Missing python3" >&2; exit 1; }
    runtime="{{odin_home}}/core/sys/wasm/js/odin.js"
    [[ -f "$runtime" ]] || { echo "Missing $runtime; run: just setup-odin" >&2; exit 1; }
    mkdir -p "{{web_dir}}"
    cp "{{web_binary}}" "$runtime" "{{web_dir}}/"
    cat > "{{web_dir}}/index.html" <<'EOF'
    <!doctype html>
    <html lang="en">
    <head>
    <meta charset="utf-8">
    <title>{{name}}</title>
    <style>body{background:#111;color:#8f8;font:14px/1.4 monospace}</style>
    </head>
    <body>
    <pre id="console"></pre>
    <script src="odin.js"></script>
    <script>
    odin.runWasm("{{name}}-web.wasm", document.getElementById("console")).catch(err => {
    	document.getElementById("console").textContent += String(err);
    	console.error(err);
    });
    </script>
    </body>
    </html>
    EOF
    echo "Serving http://127.0.0.1:{{port}} (Ctrl-C to stop)"
    python3 -m http.server "{{port}}" --bind 127.0.0.1 --directory "{{web_dir}}"

# Rerun on edits; refresh the list when files are added or removed. Requires entr.
[group('run')]
[script]
watch:
    command -v entr >/dev/null || { echo "Install entr (Arch: sudo pacman -S entr)" >&2; exit 1; }
    while :; do
        files="$(find "{{source}}" -type f -name '*.odin' -print)"
        [[ -n "$files" ]] || { echo "No .odin files under {{source}}" >&2; exit 1; }
        status=0
        printf '%s\n' "$files" | entr -rcd just --justfile "{{justfile()}}" run || status=$?
        # entr exits 2 when directory entries change: rebuild the watch list.
        [[ "$status" -eq 2 ]] || exit "$status"
    done

# --- quality ----------------------------------------------------------------

# Run @(test) procedures; extra flags go to `odin test`.
[group('quality')]
test *flags:
    "{{odin}}" test "{{source}}" {{flags}}

# Type-check without generating code.
[group('quality')]
check:
    "{{odin}}" check "{{source}}"

# Strict vet and style checks; warnings are errors.
[group('quality')]
lint:
    "{{odin}}" check "{{source}}" -vet -vet-tabs -vet-style -strict-style -warnings-as-errors

# Format only the selected package directory, not nested packages.
[group('quality')]
[script]
fmt:
    [[ -d "{{source}}" ]] || { echo "Missing {{source}}" >&2; exit 1; }
    while IFS= read -r -d '' file; do
        "{{odinfmt}}" -w "$file"
    done < <(find "{{source}}" -maxdepth 1 -type f -name '*.odin' -print0)

# Show formatting diffs without touching files.
[group('quality')]
[script]
fmt-check:
    [[ -d "{{source}}" ]] || { echo "Missing {{source}}" >&2; exit 1; }
    failed=0
    while IFS= read -r -d '' file; do
        "{{odinfmt}}" "$file" | diff -u -L "$file" -L "$file (odinfmt)" "$file" - || failed=1
    done < <(find "{{source}}" -maxdepth 1 -type f -name '*.odin' -print0)
    exit "$failed"

# Generate package documentation from doc comments.
[group('quality')]
doc:
    "{{odin}}" doc "{{source}}"

# Format, lint, test, build.
[group('quality')]
all: fmt lint test build

# Non-mutating checks for CI.
[group('quality')]
ci: fmt-check lint test build
