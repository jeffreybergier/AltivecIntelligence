include ../slices.mk
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.DELETE_ON_ERROR:
WORK := $(BUILD_ROOT)/work
SRC := $(WORK)/src
OLD := $(WORK)/legacy
GFX_SRC := $(WORK)/gfx
INPUTS := Makefile build.mk ../dependencies.mk ../slices.mk ../../altivec_toolchains.mk
PATCH := patch --batch --forward --no-backup-if-mismatch -F0 -p0

.PHONY: all $(ARCHES)
all: $(ARCHES)
	mkdir -p $(BUILD_ROOT)/lib $(BUILD_ROOT)/include/SDL2
	cp $(SRC)/include/*.h $(GFX_SRC)/SDL2_*.h $(BUILD_ROOT)/include/SDL2/
	cp $(SRC)/LICENSE.txt $(BUILD_ROOT)/lib/SDL2-LICENSE.txt
	# COPYING is just a link; the image filter notice credits both authors.
	awk '/^Copyright/ {show=1} /^\*\// {exit} show' $(GFX_SRC)/SDL2_imageFilter.c \
	  > $(BUILD_ROOT)/lib/SDL2_gfx-LICENSE.txt
	for lib in libSDL2.a libSDL2_gfx.a; do \
	  $(FAT) -create $(foreach a,$(ARCHES),$(WORK)/$(a)/$$lib) -output $(BUILD_ROOT)/lib/$$lib; \
	  $(FAT) $(BUILD_ROOT)/lib/$$lib -verify_arch $(ARCHES); \
	done

$(GFX_SRC)/.ready: $(INPUTS) gfx.patch tarballs/$(GFX)
	rm -rf $(GFX_SRC)
	mkdir -p $(GFX_SRC)
	tar -xzf tarballs/$(GFX) --strip-components=1 -C $(GFX_SRC)
	$(PATCH) -d $(GFX_SRC) < gfx.patch
	touch $@

# One shared header set for each universal archive. The platform header needs
# the lower deployment guard for consumers as well as for the legacy build.
PATCHES := $(wildcard common/*.patch $(PLATFORM)/*.patch)
$(SRC)/.ready: $(INPUTS) config.h $(PATCHES) tarballs/$(SDL)
	rm -rf $(SRC)
	mkdir -p $(SRC)
	tar -xzf tarballs/$(SDL) --strip-components=1 -C $(SRC)
ifeq ($(PLATFORM),mac)
	$(PATCH) -d $(SRC) < tarballs/$(PPC)
endif
	cat config.h >> $(SRC)/include/SDL_config.h
	$(foreach f,$(PATCHES),$(PATCH) -d $(SRC) < $(f);)
	touch $@

# Only replace Cocoa on Apple GCC. The ports GCC patch also covers files for
# unrelated backends; select only the drivers compiled in this configuration.
$(OLD)/.ready: $(SRC)/.ready tarballs/$(COCOA) $(wildcard legacy/*.patch)
	rm -rf $(OLD)
	cp -R $(SRC) $(OLD)
	rm -rf $(OLD)/src/video/cocoa $(OLD)/.ready
	tar -xzf tarballs/$(COCOA) --strip-components=1 -C $(OLD) --wildcards '*/src/video/cocoa/*'
	awk '/^diff --git / { use = $$3 ~ /^src\/(file|filesystem|locale|misc)\// } use' \
	  tarballs/$(GCC_PATCH) | $(PATCH) -d $(OLD)
	$(foreach f,$(addprefix tarballs/,$(COCOA_PATCHES)) $(wildcard legacy/*.patch),$(PATCH) -d $(OLD) < $(f);)
	touch $@

$(filter ppc i386,$(ARCHES)): $(OLD)/.ready $(GFX_SRC)/.ready
$(filter-out ppc i386,$(ARCHES)): $(SRC)/.ready $(GFX_SRC)/.ready
$(ARCHES):
	$(MAKE) -f slice.mk PLATFORM=$(PLATFORM) ARCH=$@ SRC=$(dir $<) GFX_SRC=$(GFX_SRC)
