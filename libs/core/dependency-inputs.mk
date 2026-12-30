# Ask each dependency's Makefile whether its pinned inputs changed. Explicit
# external prefixes stay caller-owned. Never trust a prior copy in build-*/lib.
.PHONY: curl-ready sqlite-ready
curl-ready:
ifeq ($(abspath $(CURL_DIR)),$(abspath ../libcurl/build-$(PLATFORM)))
	$(MAKE) -C ../libcurl -f Makefile-$(PLATFORM) static
endif

sqlite-ready:
ifeq ($(abspath $(SQLITE_DIR)),$(abspath ../sqlite/build-$(PLATFORM)))
	$(MAKE) -C ../sqlite -f Makefile-$(PLATFORM) static
endif

NOTICES := $(PUBLIC_LIB_DIR)/AltivecCore-Licenses.txt
$(PUBLIC_INCLUDE_DIR)/.stamp: $(NOTICES)
$(NOTICES): $(CJSON_DIR)/LICENSE curl-ready
	mkdir -p $(@D)
	@set -e; { \
	  if test -f "$(CURL_DIR)/lib/licenses.txt"; then \
	    cat "$(CURL_DIR)/lib/licenses.txt"; \
	  else \
	    echo ' [!] Supply notices separately for the external networking libraries.' >&2; \
	  fi; \
	  echo; echo 'cJSON'; cat $<; \
	  echo; echo 'SQLite is in the public domain.'; \
	} > $@.tmp
	mv $@.tmp $@

$(addprefix $(PUBLIC_LIB_DIR)/,$(CURL_PUBLIC_FILES)): $(PUBLIC_LIB_DIR)/%: curl-ready
	mkdir -p $(@D)
	cp $(CURL_DIR)/lib/$* $@

$(addprefix $(PUBLIC_LIB_DIR)/,$(SQLITE_PUBLIC_FILES)): $(PUBLIC_LIB_DIR)/%: sqlite-ready
	mkdir -p $(@D)
	cp $(SQLITE_DIR)/lib/$* $@
