include ../slices.mk
include ../download.mk

SQLITE_DIR := sqlite-amalgamation-$(SQLITE_VER)
SQLITE_ZIP := $(SQLITE_DIR).zip
SQLITE_URLS := $(foreach host,sqlite.org www2.sqlite.org www3.sqlite.org,https://$(host)/$(SQLITE_YEAR)/$(SQLITE_ZIP))
SRC := $(BUILD_ROOT)/intermediate/$(SQLITE_DIR)
THIN := $(BUILD_ROOT)/prefix
SQLITE_CFLAGS := -O2 -DSQLITE_THREADSAFE=1 -DSQLITE_OMIT_LOAD_EXTENSION=1 -DHAVE_USLEEP=1
ifeq ($(PLATFORM),phone)
SQLITE_CFLAGS += -DHAVE_GETHOSTUUID=0
endif

.PHONY: all static clean
all: static
static: $(BUILD_ROOT)/lib/libsqlite3.a $(BUILD_ROOT)/include/sqlite3.h
	$(FAT) $< -verify_arch $(ARCHES)

$(TARBALL_DIR)/$(SQLITE_ZIP): force-download-check | $(TARBALL_DIR)
	$(call download_to_target,$(SQLITE_URLS),$(SQLITE_SHA256))

$(SRC)/.extracted: $(TARBALL_DIR)/$(SQLITE_ZIP) ../dependencies.mk
	mkdir -p $(dir $(SRC))
	unzip -qo $< -d $(dir $(SRC))
	touch $@

$(BUILD_ROOT)/include/sqlite3.h: $(SRC)/.extracted
	mkdir -p $(@D)
	cp $(SRC)/sqlite3.h $@

$(THIN)/%/lib/libsqlite3.a: $(SRC)/.extracted $(MAKEFILE_LIST)
	@echo "--- Building SQLite $(SQLITE_VER) ($*) ---"
	mkdir -p $(@D)
	$(if $(call legacy,$*),MACOSX_DEPLOYMENT_TARGET=10.4) $(CC_$*) $(FLAGS_$*) \
	  $(SQLITE_CFLAGS) $(if $(call legacy,$*),-DHAVE_STDATOMIC_H=0) \
	  -c $(SRC)/sqlite3.c -o $(@D)/sqlite3.o
	$(call ar,$*) rc $@ $(@D)/sqlite3.o
	$(call ranlib,$*) $@

$(BUILD_ROOT)/lib/libsqlite3.a: $(foreach a,$(ARCHES),$(THIN)/$(a)/lib/libsqlite3.a)
	mkdir -p $(@D)
	$(FAT) -create $^ -output $@

clean:
	rm -rf $(BUILD_ROOT)
