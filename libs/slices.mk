# Apple dependency builds run from libs/{libcurl,sqlite}.
include ../../altivec_toolchains.mk
.DEFAULT_GOAL := all
BUILD_ROOT := $(CURDIR)/build-$(PLATFORM)
LEGACY_FLAGS := -mmacosx-version-min=10.4 -fno-stack-protector -fno-common \
                -fno-zero-initialized-in-bss -fPIC

ifeq ($(PLATFORM),mac)
ARCHES := ppc i386 x86_64 arm64
FAT := $(LIPO)
CC_ppc = $(COMPILER_PPC)
CC_i386 = $(COMPILER_X86)
CC_x86_64 = $(COMPILER_X64)
CC_arm64 = $(COMPILER_ARM64)
FLAGS_ppc = -arch ppc -isysroot $(SDK_PPC_PATH) $(LEGACY_FLAGS)
FLAGS_i386 = -arch i386 -isysroot $(SDK_X86_PATH) $(LEGACY_FLAGS)
FLAGS_x86_64 = -target x86_64-apple-macos10.9 -isysroot $(SDK_X64_PATH) -B$(MODERN_BIN)
FLAGS_arm64 = -target arm64-apple-macos11.0 -isysroot $(SDK_ARM64_PATH) -B$(MODERN_BIN)
else ifeq ($(PLATFORM),phone)
ARCHES := armv7 arm64
FAT := $(LIPO_MODERN)
CC_armv7 = $(COMPILER_IOS)
CC_arm64 = $(COMPILER_IOS)
FLAGS_armv7 = -target armv7-apple-ios5.0 -isysroot $(SDK_IOS_PATH) -arch armv7 -B$(MODERN_BIN)
FLAGS_arm64 = -target arm64-apple-ios7.0 -isysroot $(SDK_IOS_PATH) -arch arm64 -B$(MODERN_BIN)
else
$(error Unknown Apple platform $(PLATFORM))
endif

legacy = $(filter ppc i386,$1)
ar = $(if $(call legacy,$1),$(AR_LEGACY),$(AR_MODERN))
ranlib = $(if $(call legacy,$1),$(RANLIB_LEGACY),$(RANLIB_MODERN))
