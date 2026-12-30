# Standalone SDL2 for Apple targets

[SDLHello](../apps/SDLHello/) is a single C app using SDL 2.32.10. Click the
little Mac, tap it, or press Space to make it wink. Escape quits on Mac.

## Use it

In an Altivec container with SDKs installed:

```sh
make -C /altivec/apps/SDLHello release PLATFORM=mac
make -C /altivec/apps/SDLHello release PLATFORM=phone
```

The results under `apps/SDLHello/build/` are
`macOS/release/SDLHello/SDLHello.zip` and `iOS/release/SDLHello/SDLHello.ipa`.
For other declarative app products, add `MyApp_SDL2 = static`, include
`<SDL2/SDL.h>` and define `int main(int argc, char **argv)`. On iOS, let SDL's
entry point call `UIApplicationMain`; don't add a second application main.
The product rule supplies Apple frameworks, search paths and a license file.

This is **not part of AltivecCore**. The two `AltivecSDL2` release ZIPs contain
`include/SDL2/`, `lib/libSDL2.a` and `lib/SDL2-LICENSE.txt`. Set `ALTIVECSDL2_DIR`
to the unpacked platform directory to override the image copy. There is no
framework to embed, runtime package manager or separate SDLmain library.

| Product | Slices and minimum OS | Video |
| --- | --- | --- |
| `libs/sdl2/build-mac` | PPC/i386 10.4, x86_64 10.9, arm64 11.0 | Cocoa, OpenGL |
| `libs/sdl2/build-phone` | armv7 5.0, arm64 7.0 | UIKit, OpenGL ES |

The initial profile targets graphics, events, keyboard, mouse, touch and timers.
It omits native audio, physical game controllers, HID, haptics, motion sensors,
Metal and Vulkan. The dummy audio driver is not sound output. No SDL extensions
or HELM-specific lifecycle changes are included.

## Build and verify

From a checkout mounted at `/altivec`, run `make -C libs/sdl2 -j8 test`.
`mac` and `phone` can also be built individually. `make -C libs/sdl2 package`
creates the ZIPs from the prebuilt outputs. `prune-intermediates` removes the
extracted sources and objects, leaving the installed SDK. `clean` removes
outputs but keeps the verified download cache. No source checkout or network
is needed to build an app against the prebuilt library.

The image builds SDL before deleting the Apple SDKs. `libs/sdl2/test.sh` then
builds SDLHello from the public package, checks all six slices and deployment
commands, rejects extra runtime dependencies, and checks for the weak Leopard
keyboard imports that crash on Tiger. This does not run the apps.

For runtime testing, launch the extracted app on Tiger PPC. Click the teal
face, press Space, then Escape. Install the signed IPA on the disposable iOS 6
VM, open the SDLHello icon (or `altivec-sdlhello://`), and tap the face.
Both should switch to an orange wink. The iOS 6 test is **not** an iOS 5 test.

## Backport provenance

Upstream tarballs and PowerPC Ports patches are HTTPS downloads, pinned and
SHA-256 verified on every use, including cache hits. See `libs/dependencies.mk`
and `libs/sdl2/Makefile`. Keep third-party sources and downloaded patches out
of Git; only the Altivec adjustments are stored here.

- [PowerPC Ports](https://github.com/macos-powerpc/powerpc-ports/tree/d467791ea03f4a990e274ed49f24e0f8ee6c9b45/devel/libsdl2)
  provides the PowerPC, GCC, Cocoa, cursor and big-endian OpenGL patches. Only
  the two legacy Mac slices substitute SDL 2.0.3's `src/video/cocoa`. Our
  adjustments use Tiger Keyboard Layout Services instead of Leopard TIS,
  avoid fast enumeration, and preserve generic PPC rather than requiring G4.
  Modern Mac retains upstream Cocoa and uses a guarded OS-version query.
- The UIKit patch adapts the pre-iOS 8 paths removed by upstream
  [f8f562d](https://github.com/libsdl-org/SDL/commit/f8f562dace406d48ca754dae5a95e2880cba492b).
  It also handles the 8.4 SDK's missing declarations and pre-iOS 6 collection
  accessors, screen scale, rotation, alerts and ES version checks. Upstream
  UIKit and modern Cocoa use ARC; the legacy Mac backend remains MRC.
