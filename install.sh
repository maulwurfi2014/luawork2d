#!/bin/bash
# Create a self-contained game project without changing your system settings.
set -euo pipefail

if [ "$#" -gt 1 ] || [ "${1:-}" = "--help" ]; then
    echo "Usage: bash install.sh [new-project-directory]"
    echo "The default is ~/luawork2d-game."
    exit 0
fi
if [ "$(uname -s)" != Darwin ] || [ "$(sw_vers -productVersion | cut -d. -f1)" -lt 12 ]; then
    echo "This build of luawork2d requires macOS 12 or later." >&2
    exit 1
fi

source_dir=$(cd "$(dirname "$0")" && pwd)
target=${1:-"$HOME/luawork2d-game"}
case "$target" in /*) ;; *) target="$PWD/$target";; esac
if [ -e "$target" ] || [ -L "$target" ]; then
    echo "$target already exists. Please choose a new folder name." >&2
    exit 1
fi

if ! xcrun --find clang >/dev/null 2>&1; then
    echo "Install the Apple Command Line Tools with xcode-select --install, then try again." >&2
    exit 1
fi
mkdir -p "$(dirname "$target")"
mkdir "$target"
for name in main.lua luawork2d.lua engine assets .vscode README.md .gitignore; do
    cp -R "$source_dir/$name" "$target/"
done
echo "Building luawork2d locally from source..."
bash "$target/engine/build.sh"
(cd "$target" && ./engine/luawork2d --check main.lua)
printf '\nReady! Open this folder in VS Code and press F5.\n%s\n' "$target"
printf 'Or run your game in Terminal with\n  cd %q && ./engine/luawork2d\n' "$target"

# Remove only this installer after the build and first-frame check succeeded.
if [ "${BASH_SOURCE[0]}" = "$0" ] && [ "$(basename "$0")" = "install.sh" ]; then
    rm -f "$source_dir/install.sh"
fi
