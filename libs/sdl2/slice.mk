include ../slices.mk
.DELETE_ON_ERROR:
OUT := $(BUILD_ROOT)/work/$(ARCH)
CC := $(CC_$(ARCH))
FLAGS := $(FLAGS_$(ARCH)) -std=gnu99 -O2 -I$(SRC)include
DIRS := . atomic audio audio/dummy cpuinfo dynapi events file file/cocoa \
  filesystem/cocoa haptic haptic/dummy hidapi joystick joystick/virtual libm \
  loadso/dlopen locale locale/macosx misc power render render/software \
  sensor sensor/dummy stdlib thread thread/pthread timer timer/unix video \
  video/dummy video/yuv2rgb
ifeq ($(PLATFORM),mac)
DIRS += misc/macosx power/macosx render/opengl video/cocoa
else
DIRS += main/uikit misc/ios power/uikit render/opengles render/opengles2 video/uikit
endif
# Upstream's current Objective-C backends require ARC; Tiger uses only MRC.
ifeq ($(call legacy,$(ARCH)),)
OBJC_FLAGS := -fobjc-arc -fblocks
endif
# Skip empty or inapplicable translation units in the upstream directories.
OMIT := %/imKStoUCS.c %/SDL_audiodev.c %/SDL_d3dmath.c %/SDL_egl.c \
  %/SDL_keysym_to_scancode.c %/SDL_mslibc.c %/SDL_scancode_tables.c \
  %/SDL_vulkan_utils.c %/yuv_rgb_lsx.c %metalview.m %vulkan.m %cocoaopengles.m
ifeq ($(PLATFORM),phone)
OMIT += %/SDL_dynapi.c
endif
ifeq ($(filter i386 x86_64,$(ARCH)),)
OMIT += %/yuv_rgb_sse.c
endif
SOURCES := $(filter-out $(OMIT),$(foreach d,$(DIRS),$(wildcard $(SRC)src/$(d)/*.c $(SRC)src/$(d)/*.m)))
OBJECTS := $(patsubst $(SRC)src/%,$(OUT)/%.o,$(SOURCES))

.PHONY: all
all: $(OUT)/libSDL2.a
$(OUT)/libSDL2.a: $(OBJECTS)
	@rm -f $@
	@$(call ar,$(ARCH)) rc $@ $^
	@$(call ranlib,$(ARCH)) $@
$(OUT)/%.o: $(SRC)src/% $(SRC).ready slice.mk
	@mkdir -p $(@D)
	@$(CC) $(FLAGS) $(if $(filter %.m,$<),$(OBJC_FLAGS)) -c $< -o $@
