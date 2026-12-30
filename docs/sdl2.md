# Standalone SDL2 for Apple targets

[SDLHello](../apps/SDLHello/) is a single C app using SDL 2.32.10. Click the
little Mac, tap it, or press Space for a wink, two SDL2_gfx sound waves and a
short synthesized chirp. Escape quits on Mac. The face also works without a
speaker.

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
The product rule supplies Apple frameworks, search paths and license files.
For SDL2_gfx primitives, include `<SDL2/SDL2_gfxPrimitives.h>` and select both:

```make
MyApp_SDL2 = static
MyApp_SDL2_GFX = static
```

This is **not part of AltivecCore**. The two `AltivecSDL2` release ZIPs contain
`include/SDL2/`, `lib/libSDL2.a`, `lib/libSDL2_gfx.a` and both license notices
in `lib/`. Set `ALTIVECSDL2_DIR`
to the unpacked platform directory to override the image copy. There is no
framework to embed, runtime package manager or separate SDLmain library.

| Product | Slices and minimum OS | Video |
| --- | --- | --- |
| `libs/sdl2/build-mac` | PPC/i386 10.4, x86_64 10.9, arm64 11.0 | Cocoa, OpenGL |
| `libs/sdl2/build-phone` | armv7 5.0, arm64 7.0 | UIKit, OpenGL ES |

## Audio and graphics contract

- All six slices must support SDL callback and queued playback through Apple's
  default output. Use the Default Output Audio Unit on Tiger and upstream
  Audio Queues on modern Mac and iOS. A missing audio device must not prevent
  video or input. The Tiger driver offers playback only. It uses signed 16-bit
  stereo in native byte order, with SDL converting other client formats. Capture
  is not part of the tested contract on any platform.
- Ship SDL2_gfx 1.0.4 (primitives, rotozoom, image filters and frame timing)
  as `libSDL2_gfx.a` alongside SDL. `MyApp_SDL2_GFX = static` requires
  `MyApp_SDL2 = static`; plain SDL products need no gfx archive or notice.
- SDLHello must draw using gfx and queue a short sound on interaction. Check
  each binary's native imports, deployment floor and notices. Exercise the
  sample on Tiger PPC and iOS 6 and distinguish callback activity from audible
  hardware playback. Never count the dummy driver as native audio.
- No HELM changes, external audio services, hardware controller backports,
  HID, haptics, motion sensors, Metal or Vulkan.

## Build and verify

From a checkout mounted at `/altivec`, run `make -C libs/sdl2 -j8 test`.
`mac` and `phone` can also be built individually. `make -C libs/sdl2 package`
creates the ZIPs from the prebuilt outputs. `prune-intermediates` removes the
extracted sources and objects, leaving the installed SDK. `clean` removes
outputs but keeps the verified download cache. No source checkout or network
is needed to build an app against the prebuilt library.

Before the image discards the Apple SDKs, `libs/sdl2/test.sh` links SDLHello
and the runtime probe against the public package. It checks all six slices and
deployment commands, Core Audio imports, optional iOS 6 symbols and notices.
It rejects extra runtime dependencies and the Leopard keyboard imports that
crash on Tiger. This does not run the apps.

For runtime testing, launch the extracted app on Tiger PPC. Click the teal
face, press Space, then Escape. Install the signed IPA on the disposable iOS 6
VM, open the SDLHello icon (or `altivec-sdlhello://`), and tap the face.
Both should switch to an orange wink with two arcs. The iOS 6 test is **not**
an iOS 5 test.

To check actual playback callbacks, build the probe instead of the demo:

```sh
for p in mac phone; do
  make -C /altivec/apps/SDLHello PLATFORM=$p BUILD_ROOT=/tmp/sdl-probe \
    SDLHello_SOURCES=/altivec/libs/sdl2/test-playback.c release
done
```

On a disposable Mac with an output device, run the packaged executable in a
terminal. For iOS, install the probe IPA **in place of** SDLHello (same bundle
ID), launch it and read `Documents/playback.txt` in its container. Look for
`PASS` after the gfx checks, native driver check, queue drain, reopen and
callback count. Use a fresh session to avoid reading stale results. A virtual
USB sound card works on Tiger, but emulated audio can drop frames. Passing the
probe does not establish physical speaker output or fidelity.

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
- `legacy/tiger.c` uses the Component Manager, not Leopard Audio Queues.
  The common audio patch keeps the mixer mutex and buffers alive until the
  backend stops its callbacks. `phone/audio.patch` guards iOS 6 notifications,
  uses older sample-rate and category methods on iOS 5 and detaches observers
  before disposing the queue.
- `gfx.patch` keeps the portable image filters active even on MMX-capable CPUs:
  the assembly routines are not built and their stubs do not process pixels.
