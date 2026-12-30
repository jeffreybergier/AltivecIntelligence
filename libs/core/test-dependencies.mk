# Run after Core packaging: make -f test-dependencies.mk PLATFORM=mac (or phone).
include ../slices.mk
OUT := $(BUILD_ROOT)/intermediate/probes
LIB := $(BUILD_ROOT)/lib
FRAMEWORKS := -framework Foundation -framework CoreFoundation
ifeq ($(PLATFORM),mac)
FRAMEWORKS += -framework SystemConfiguration
endif

.PHONY: all $(ARCHES)
all: $(ARCHES)
$(ARCHES):
	@echo "  > Checking $(PLATFORM) $@ Core consumer"
	mkdir -p $(OUT)
	$(if $(call legacy,$@),MACOSX_DEPLOYMENT_TARGET=10.4) $(CC_$@) $(FLAGS_$@) \
	  -std=gnu99 -I$(BUILD_ROOT)/include test-dependencies.c \
	  $(LIB)/libAltivecCore.a $(FRAMEWORKS) $(if $(call legacy,$@),-lgcc_s.10.4) \
	  -o $(OUT)/static-$@
ifeq ($(PLATFORM),mac)
	$(if $(call legacy,$@),MACOSX_DEPLOYMENT_TARGET=10.4) $(CC_$@) $(FLAGS_$@) \
	  -std=gnu99 -I$(LIB)/AltivecCore.framework/Headers test-dependencies.c \
	  -F$(LIB) -framework AltivecCore -o $(OUT)/dynamic-$@
endif
