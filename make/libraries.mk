# Prebuilt engine libraries are explicit per-product choices: static or dynamic.
ALTIVECCORE_DIR ?= $(ALTIVEC_ROOT)/libs/core/build-$(if $(filter macOS,$(ALTIVEC_PLATFORM)),mac,phone)
ALTIVECCOCOA_DIR ?= $(ALTIVEC_ROOT)/libs/cocoa/build-$(if $(filter macOS,$(ALTIVEC_PLATFORM)),mac,phone)
ALTIVECSQLITE_DIR ?= $(ALTIVEC_ROOT)/libs/cocoa-sqlite/build-$(if $(filter macOS,$(ALTIVEC_PLATFORM)),mac,phone)
$(foreach p,$(PRODUCTS),$(if $($(p)_SQLITE),$(if $($(p)_CORE),,$(error $(p)_SQLITE requires explicit $(p)_CORE linkage))))
ALTIVECSDL2_DIR ?= $(ALTIVEC_ROOT)/libs/sdl2/build-$(if $(filter macOS,$(ALTIVEC_PLATFORM)),mac,phone)
ifeq ($(ALTIVEC_PLATFORM),macOS)
sdl2_link := -framework Cocoa -framework Carbon -framework IOKit -framework OpenGL -framework CoreAudio -framework AudioUnit -framework AudioToolbox -lobjc
else ifeq ($(ALTIVEC_PLATFORM),iOS)
sdl2_link := -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore -framework OpenGLES -framework AudioToolbox -framework AVFoundation -lobjc
endif
# Link the extension before its SDL dependency for single-pass linkers.
define sdl2_gfx_library
ifneq ($(strip $($(1)_SDL2_GFX)):$(strip $($(1)_SDL2)),static:static)
$$(error $(1)_SDL2_GFX requires static linkage and $(1)_SDL2 = static)
endif
$(1)_STATIC_LIBS += $(ALTIVECSDL2_DIR)/lib/libSDL2_gfx.a
$(1)_RESOURCES += $(if $(filter app,$($(1)_TYPE)),$(ALTIVECSDL2_DIR)/lib/SDL2_gfx-LICENSE.txt)
endef
$(foreach p,$(PRODUCTS),$(if $($(p)_SDL2_GFX),$(eval $(call sdl2_gfx_library,$(p)))))

define sdl2_library
ifneq ($(strip $($(1)_SDL2)),static)
$$(error $(1)_SDL2 requires static linkage)
endif
$(1)_FLAGS += -I$(ALTIVECSDL2_DIR)/include -I$(ALTIVECSDL2_DIR)/include/SDL2
$(1)_STATIC_LIBS += $(ALTIVECSDL2_DIR)/lib/libSDL2.a
$(1)_LDFLAGS += $(or $(sdl2_link),$(error $(1)_SDL2 requires macOS or iOS))
ifeq ($(ALTIVEC_PLATFORM),macOS)
$(1)_LDFLAGS_x86_64 += -framework CoreVideo
$(1)_LDFLAGS_arm64 += -framework CoreVideo
endif
$(1)_RESOURCES += $(if $(filter app,$($(1)_TYPE)),$(ALTIVECSDL2_DIR)/lib/SDL2-LICENSE.txt)
endef
$(foreach p,$(PRODUCTS),$(if $($(p)_SDL2),$(eval $(call sdl2_library,$(p)))))

define engine_libraries
$(1)_FLAGS += $(if $($(1)_SQLITE),-I$(ALTIVECSQLITE_DIR)/include) $(if $($(1)_CORE),-I$(ALTIVECCORE_DIR)/include) $(if $($(1)_COCOA),-I$(ALTIVECCOCOA_DIR)/include)
$(1)_STATIC_LIBS += $(if $($(1)_SQLITE),$(ALTIVECSQLITE_DIR)/lib/libAltivecCocoaSQLite.a) $(if $(filter static,$($(1)_COCOA)),$(ALTIVECCOCOA_DIR)/lib/libAltivecCocoa.a) $(if $(filter static,$($(1)_CORE)),$(ALTIVECCORE_DIR)/lib/libAltivecCore.a)
$(1)_LDFLAGS += $(if $(filter dynamic,$($(1)_CORE)),-F$(ALTIVECCORE_DIR)/lib -framework AltivecCore) $(if $(filter dynamic,$($(1)_COCOA)),-F$(ALTIVECCOCOA_DIR)/lib -framework AltivecCocoa) $(if $(filter static,$($(1)_COCOA)),-framework Security $(if $(filter macOS,$(ALTIVEC_PLATFORM)),-framework WebKit -framework CoreServices -framework ApplicationServices,-framework CoreText))
$(1)_LDFLAGS += $(if $(and $(filter macOS,$(ALTIVEC_PLATFORM)),$(filter static,$($(1)_CORE))),-framework CoreFoundation -framework SystemConfiguration)
$(1)_FRAMEWORKS += $(if $(filter dynamic,$($(1)_CORE)),$(ALTIVECCORE_DIR)/lib/AltivecCore.framework) $(if $(filter dynamic,$($(1)_COCOA)),$(ALTIVECCOCOA_DIR)/lib/AltivecCocoa.framework)
$(1)_DYNAMIC_LIBS = $(foreach f,$($(1)_FRAMEWORKS),$(f)/$(basename $(notdir $(f))))
$(1)_RESOURCES += $(if $(and $(filter app,$($(1)_TYPE)),$($(1)_CORE)),$(ALTIVECCORE_DIR)/lib/cacert.pem)
$(1)_RESOURCES += $(if $(and $(filter app,$($(1)_TYPE)),$(filter static,$($(1)_CORE))),$(wildcard $(ALTIVECCORE_DIR)/lib/AltivecCore-Licenses.txt))
$(1)_FONTS += $(if $(and $(filter app,$($(1)_TYPE)),$(filter static,$($(1)_COCOA))),$(wildcard $(ALTIVECCOCOA_DIR)/Resources/Fonts/*))
endef
$(foreach p,$(PRODUCTS),$(eval $(call engine_libraries,$(p))))

$(foreach p,$(PRODUCTS),$(eval $(p)_DYNAMIC_LIBS := $(foreach f,$($(p)_FRAMEWORKS),$(f)/$(basename $(notdir $(f))))))

ifeq ($(ALTIVEC_PLATFORM),iOS)
$(foreach p,$(PRODUCTS),$(if $(filter dynamic,$($(p)_CORE) $($(p)_COCOA)),$(error iOS product $(p) requires static CORE/COCOA linkage)))
endif
