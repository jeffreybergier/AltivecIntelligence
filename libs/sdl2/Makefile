# Build the two SDK products independently. Do not use the host SDL config.
.DEFAULT_GOAL := all
include ../download.mk

SDL := SDL2-$(SDL2_VER).tar.gz
GFX := SDL2_gfx-$(SDL2_GFX_VER).tar.gz
COCOA := SDL2-$(SDL2_COCOA_VER).tar.gz
PORTS := https://raw.githubusercontent.com/macos-powerpc/powerpc-ports/$(SDL2_PORTS_REV)/devel/libsdl2/files
PPC := 0001-Fixes-for-PowerPC.patch
GCC := 0002-gcc-build.patch
VIDEO := 0003-Cocoa-adjustments-to-fix-build.patch
MOUSE := src_video_cocoa_SDL_cocoamouse.m-tiger.diff
YUV := 0009-opengl-uyvy-big-endian.patch
PATCHES := $(PPC) $(GCC) $(VIDEO) $(MOUSE) $(YUV)
SHA_$(PPC) := a972a0d4236f32d1a6b2c0b01c04f4565561d774c373837b971b9e7bc319cc93
SHA_$(GCC) := 5699bd79340436827e6491473f378f788fd304c33ceee2cf932b127a77a0d65d
SHA_$(VIDEO) := 5988969aae13ec99f8d831fdecf34c08362c612c93867285da8aa4053ed6a2ba
SHA_$(MOUSE) := be88b2a0b059af34139d655547254dc620d6ab6c06a4918d2b531fc016e831c6
SHA_$(YUV) := f6ff1a8933435a7f18d1b7517290db8891e95a07b2fa5f9d93b5fc027cdfb240

tarballs/$(SDL): force-download-check | tarballs
	$(call download_to_target,https://github.com/libsdl-org/SDL/releases/download/release-$(SDL2_VER)/$(SDL) https://www.libsdl.org/release/$(SDL),$(SDL2_SHA256))
tarballs/$(GFX): force-download-check | tarballs
	$(call download_to_target,https://www.ferzkopp.net/Software/SDL2_gfx/$(GFX),$(SDL2_GFX_SHA256))
tarballs/$(COCOA): force-download-check | tarballs
	$(call download_to_target,https://www.libsdl.org/release/$(COCOA),$(SDL2_COCOA_SHA256))
$(addprefix tarballs/,$(PATCHES)): force-download-check | tarballs
	$(call download_to_target,$(PORTS)/$(@F),$(SHA_$(@F)))

.PHONY: all mac phone test clean prune-intermediates package
all: mac phone
mac: $(addprefix tarballs/,$(COCOA) $(PATCHES))
mac phone: tarballs/$(SDL) tarballs/$(GFX)
	$(MAKE) -f build.mk PLATFORM=$@ SDL=$(SDL) COCOA=$(COCOA) GFX=$(GFX) \
	  PPC=$(PPC) GCC_PATCH=$(GCC) COCOA_PATCHES='$(VIDEO) $(MOUSE) $(YUV)'
test: all
	+bash test.sh

# A release packages the image's already-tested SDK, not a local rebuild.
ALTIVEC_RELEASE_PREBUILT_ROOT ?= $(abspath ../..)
package:
	mkdir -p build-release
	@set -e; for pair in mac:macOS phone:iOS; do \
	  base="$(ALTIVEC_RELEASE_PREBUILT_ROOT)/libs/sdl2/build-$${pair%:*}"; \
	  out="$(CURDIR)/build-release/AltivecSDL2-$${pair#*:}-static.zip"; \
	  rm -f "$$out"; \
	  (cd "$$base" && test -s include/SDL2/SDL.h && \
	    test -s include/SDL2/SDL2_gfxPrimitives.h && \
	    zip -q -MM "$$out" include/SDL2/*.h lib/libSDL2.a lib/SDL2-LICENSE.txt \
	      lib/libSDL2_gfx.a lib/SDL2_gfx-LICENSE.txt); \
	done
prune-intermediates:
	rm -rf build-mac/work build-phone/work
clean:
	rm -rf build-mac build-phone build-release
