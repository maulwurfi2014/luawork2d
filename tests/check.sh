#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -x ./engine/luawork2d ]; then chmod u+x ./engine/luawork2d; fi
for game in main.lua examples/mini.lua examples/click.lua tests/test.lua; do
    ./engine/luawork2d --check "$game"
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash install.sh "$tmp/My game"
if bash install.sh "$tmp/My game" >/dev/null 2>&1; then
    echo "ERROR: An existing game was overwritten." >&2
    exit 1
fi
cd "$tmp/My game"
test ! -d .git
test -f .vscode/launch.json
test -x engine/luawork2d
printf 'local syntaxError = (\n' > broken.lua
if ./engine/luawork2d --check broken.lua 2> error.log; then
    echo "ERROR: A syntax error went undetected." >&2
    exit 1
fi
grep -q 'broken.lua:' error.log
./engine/luawork2d --check main.lua preview.png
test -s preview.png
echo 'Installation, error messages and PNG export passed.'
