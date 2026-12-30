include ../slices.mk
include ../download.mk

JOBS ?= $(shell getconf _NPROCESSORS_ONLN)
PREFIX := $(BUILD_ROOT)/prefix
LIB := $(BUILD_ROOT)/lib
HEADERS := $(BUILD_ROOT)/include
ARCHIVES := libcurl.a libssl.a libcrypto.a libz.a
ZLIB_TARBALL := $(TARBALL_DIR)/zlib-$(ZLIB_VER).tar.gz
OPENSSL_TARBALL := $(TARBALL_DIR)/openssl-$(OPENSSL_VER).tar.gz
CURL_TARBALL := $(TARBALL_DIR)/curl-$(CURL_VER).tar.gz
CACERT := $(TARBALL_DIR)/cacert-$(CACERT_DATE).pem
SOURCES := $(ZLIB_TARBALL) $(OPENSSL_TARBALL) $(CURL_TARBALL)

$(ZLIB_TARBALL): force-download-check | $(TARBALL_DIR)
	$(call download_to_target,https://zlib.net/fossils/$(@F) https://github.com/madler/zlib/releases/download/v$(ZLIB_VER)/$(@F),$(ZLIB_SHA256))

$(OPENSSL_TARBALL): force-download-check | $(TARBALL_DIR)
	$(call download_to_target,https://github.com/openssl/openssl/releases/download/openssl-$(OPENSSL_VER)/$(@F) https://www.openssl.org/source/$(@F),$(OPENSSL_SHA256))

$(CURL_TARBALL): force-download-check | $(TARBALL_DIR)
	$(call download_to_target,https://curl.se/download/$(@F) https://github.com/curl/curl/releases/download/curl-$(subst .,_,$(CURL_VER))/$(@F),$(CURL_SHA256))

$(CACERT): force-download-check | $(TARBALL_DIR)
	$(call download_to_target,https://curl.se/ca/$(@F),$(CACERT_SHA256))

.PHONY: all static clean prune-build-files sources
all: static
sources: $(SOURCES) $(CACERT)
static: $(BUILD_ROOT)/.built $(LIB)/cacert.pem $(LIB)/licenses.txt
	@for lib in $(ARCHIVES); do $(FAT) $(LIB)/$$lib -verify_arch $(ARCHES) || exit 1; done

$(LIB)/cacert.pem: $(CACERT) ../dependencies.mk libcurl_common.mk
	mkdir -p $(@D)
	install -m 0644 $< $@

# Extract notices from the same verified inputs, not a moving upstream branch.
$(LIB)/licenses.txt: $(SOURCES) ../dependencies.mk libcurl_common.mk
	mkdir -p $(@D)
	@set -e; { \
	  echo 'OpenSSL $(OPENSSL_VER)'; \
	  tar -xOf $(OPENSSL_TARBALL) openssl-$(OPENSSL_VER)/LICENSE.txt; \
	  echo; echo 'curl $(CURL_VER)'; \
	  tar -xOf $(CURL_TARBALL) curl-$(CURL_VER)/COPYING; \
	  echo; echo 'zlib $(ZLIB_VER)'; \
	  tar -xOf $(ZLIB_TARBALL) zlib-$(ZLIB_VER)/LICENSE; \
	} > $@.tmp
	mv $@.tmp $@

# Keep the completed outputs reusable after pruning the large source trees.
OUTPUTS := $(addprefix $(LIB)/,$(ARCHIVES)) \
           $(addprefix $(HEADERS)/,curl/curl.h openssl/ssl.h zlib.h zconf.h \
             openssl/configuration.h $(foreach a,$(ARCHES),openssl/configuration-$(a).h))
ifneq ($(filter-out $(wildcard $(OUTPUTS)),$(OUTPUTS)),)
.PHONY: $(BUILD_ROOT)/.built
endif

$(BUILD_ROOT)/.built: $(SOURCES) $(MAKEFILE_LIST) compile-slice.sh configuration-$(PLATFORM).h
	rm -f $@
	$(MAKE) -f Makefile-$(PLATFORM) assemble
	$(MAKE) -f Makefile-$(PLATFORM) prune-build-files
	touch $@

# Each inner build already runs in parallel. Do not multiply JOBS per slice.
.NOTPARALLEL: assemble
.PHONY: assemble
assemble: $(foreach arch,$(ARCHES),$(PREFIX)/$(arch)/.done)
	mkdir -p $(LIB)
	set -e; for lib in $(ARCHIVES); do \
	  $(FAT) -create $(foreach a,$(ARCHES),$(PREFIX)/$(a)/lib/$$lib) -output $(LIB)/$$lib; \
	done
	rm -rf $(HEADERS)
	cp -R $(PREFIX)/arm64/include $(HEADERS)
	@set -e; for a in $(ARCHES); do \
	  diff -qr --exclude=configuration.h $(PREFIX)/arm64/include $(PREFIX)/$$a/include; \
	  cp $(PREFIX)/$$a/include/openssl/configuration.h $(HEADERS)/openssl/configuration-$$a.h; \
	done
	cp configuration-$(PLATFORM).h $(HEADERS)/openssl/configuration.h

$(PREFIX)/%/.done: $(MAKEFILE_LIST) compile-slice.sh $(SOURCES)
	@echo "--- Building zlib $(ZLIB_VER), OpenSSL $(OPENSSL_VER), curl $(CURL_VER) ($(PLATFORM) $*) ---"
	CC="$(CC_$*)" CFLAGS="$(FLAGS_$*)" AR="$(call ar,$*)" RANLIB="$(call ranlib,$*)" \
	  JOBS="$(JOBS)" bash compile-slice.sh $(PLATFORM) $* $(abspath $(SOURCES))
	touch $@

prune-build-files:
	rm -rf $(BUILD_ROOT)/intermediate $(PREFIX) $(BUILD_ROOT)/stamps

clean:
	rm -rf $(BUILD_ROOT)
