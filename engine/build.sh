#!/bin/bash
# Only needed when modifying the native runtime.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo '1c4b4068d67061f2a2231ad2b5422e77acea1487ea9890f6320af614f4373dce  lua-5.5.1.tar.gz' | shasum -a 256 -c -
tar -xzf lua-5.5.1.tar.gz -C "$tmp"
lib="$tmp/lua-5.5.1/src"
sources=()
for file in "$lib"/*.c; do
    case "$file" in */lua.c|*/luac.c) continue;; esac
    sources+=("$file")
done
clang -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 -O2 -Wall -DLUA_USE_MACOSX \
    -I"$lib" -fobjc-arc -framework Cocoa -framework CoreText -framework ImageIO \
    mac.m "${sources[@]}" -o "$tmp/luawork2d"
codesign --force --sign - "$tmp/luawork2d"
mv "$tmp/luawork2d" luawork2d
