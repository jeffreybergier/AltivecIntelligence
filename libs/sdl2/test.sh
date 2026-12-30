#!/usr/bin/env bash
# Exercise the public product API, not the unpacked source tree.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root/libs/sdl2"
tools=${MODERN_BIN:-/osxcross/modern/bin}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for platform in mac phone; do
  if [[ $platform == mac ]]; then
    os=macOS; path=Contents/MacOS; resources=Contents/Resources
    slices=(ppc:10.4 i386:10.4 x86_64:10.9 arm64:11.0)
  else
    os=iOS; path=.; resources=.; slices=(armv7:5.0 arm64:7.0)
  fi
  test -s "build-$platform/include/SDL2/SDL.h"
  test ! -e "../core/build-$platform/include/SDL2"
  test -s "build-$platform/lib/SDL2-LICENSE.txt"
  lib="build-$platform/lib/libSDL2.a"
  "$tools/lipo" "$lib" -verify_arch "${slices[@]%:*}"
  make -C "$root/apps/SDLHello" ALTIVEC_ROOT="$root" PLATFORM="$platform" release
  app="$root/apps/SDLHello/build/$os/release/SDLHello/SDLHello.app"
  binary="$app/$path/SDLHello"
  "$tools/lipo" "$binary" -verify_arch "${slices[@]%:*}"
  test -s "$app/$resources/SDL2-LICENSE.txt"
  for entry in "${slices[@]}"; do
    arch=${entry%:*}
    "$tools/lipo" "$binary" -thin "$arch" -output "$tmp/thin"
    "$tools/otool" -L "$tmp/thin" > "$tmp/linked"
    if grep -E 'AltivecCore|libSDL|SDL2.framework|/usr/pkg/|/opt/local/' "$tmp/linked"; then
      echo "Unexpected runtime dependency on $os $arch" >&2
      exit 1
    fi
    if [[ $arch == ppc || $arch == i386 ]]; then
      # The first Tiger launch crashed on these weak Leopard imports.
      "$tools/nm" -u "$tmp/thin" > "$tmp/imports"
      if grep -E '_(TISCopyCurrentKeyboardLayoutInputSource|TISGetInputSourceProperty)$' "$tmp/imports"; then
        echo "Unexpected Leopard keyboard dependency on $arch" >&2
        exit 1
      fi
    fi
    min=$("$tools/otool" -l "$tmp/thin" | awk '
      $1 == "cmd" { check = $2 ~ /^LC_(VERSION_MIN_(MACOSX|IPHONEOS)|BUILD_VERSION)$/ }
      check && ($1 == "version" || $1 == "minos") { print $2; check = 0 }')
    echo "  > SDLHello $os $arch minimum: $min"
    [[ $min == "${entry#*:}" ]]
  done
done
