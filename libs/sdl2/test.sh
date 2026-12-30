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
  for header in gfxPrimitives imageFilter rotozoom framerate; do
    test -s "build-$platform/include/SDL2/SDL2_$header.h"
  done
  for lib in SDL2 SDL2_gfx; do
    "$tools/lipo" "build-$platform/lib/lib$lib.a" -verify_arch "${slices[@]%:*}"
  done
  # Link all four gfx modules and both playback paths in a separate build.
  make -C "$root/apps/SDLHello" ALTIVEC_ROOT="$root" PLATFORM="$platform" \
    BUILD_ROOT="$tmp/probe" SDLHello_SOURCES="$root/libs/sdl2/test-playback.c" release
  make -C "$root/apps/SDLHello" ALTIVEC_ROOT="$root" PLATFORM="$platform" release
  app="$root/apps/SDLHello/build/$os/release/SDLHello/SDLHello.app"
  binary="$app/$path/SDLHello"
  "$tools/lipo" "$binary" -verify_arch "${slices[@]%:*}"
  test -s "$app/$resources/SDL2-LICENSE.txt"
  grep -q 'Andreas Schiffler' "$app/$resources/SDL2_gfx-LICENSE.txt"
  for entry in "${slices[@]}"; do
    arch=${entry%:*}
    "$tools/lipo" "$binary" -thin "$arch" -output "$tmp/thin"
    "$tools/otool" -L "$tmp/thin" > "$tmp/linked"
    if grep -E 'AltivecCore|libSDL|SDL2.framework|/usr/pkg/|/opt/local/' "$tmp/linked"; then
      echo "Unexpected runtime dependency on $os $arch" >&2
      exit 1
    fi
    "$tools/nm" -u "$tmp/thin" > "$tmp/imports"
    if [[ $arch == ppc || $arch == i386 ]]; then
      grep -q '_AudioOutputUnitStart$' "$tmp/imports"
      # Tiger has neither Audio Queue Services nor the Leopard keyboard APIs.
      if grep -E '_AudioQueue|_(TISCopyCurrentKeyboardLayoutInputSource|TISGetInputSourceProperty)$' "$tmp/imports"; then
        echo "Unexpected Leopard dependency on $arch" >&2
        exit 1
      fi
    else
      grep -q '_AudioQueueNewOutput$' "$tmp/imports"
    fi
    if [[ $arch == armv7 ]]; then
      # AVAudioSession interruption notifications were added in iOS 6.
      "$tools/nm" -m "$tmp/thin" > "$tmp/symbols"
      for symbol in Notification TypeKey; do
        grep -q "weak external _AVAudioSessionInterruption$symbol " "$tmp/symbols"
      done
    fi
    min=$("$tools/otool" -l "$tmp/thin" | awk '
      $1 == "cmd" { check = $2 ~ /^LC_(VERSION_MIN_(MACOSX|IPHONEOS)|BUILD_VERSION)$/ }
      check && ($1 == "version" || $1 == "minos") { print $2; check = 0 }')
    echo "  > SDLHello $os $arch minimum: $min"
    [[ $min == "${entry#*:}" ]]
  done
done
