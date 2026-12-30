include ../dependencies.mk

TARBALL_DIR := tarballs
$(TARBALL_DIR):
	mkdir -p $@

# Try each checksum-verified source independently before moving to its mirror.
SOURCE_DOWNLOAD_ATTEMPTS = 3
CURL_DOWNLOAD_FLAGS = --fail --silent --show-error --location \
                      --proto '=https' --proto-redir '=https' \
                      --connect-timeout 30 --max-time 300

define download_to_target
	@set -e; \
	exec 9<"$(TARBALL_DIR)"; flock 9; \
	expected_sha256="$(2)"; \
	tmp=''; \
	cleanup() { \
	  if test -n "$$tmp"; then rm -f "$$tmp"; fi; \
	}; \
	trap cleanup EXIT; \
	trap 'exit 1' HUP INT TERM; \
	verify_download() { \
	  actual_sha256="$$(sha256sum "$$1" | awk '{print $$1}')"; \
	  test "$$actual_sha256" = "$$expected_sha256"; \
	}; \
	if test -f "$@"; then \
	  if verify_download "$@"; then \
	    echo "  > verified cached archive: $@"; \
	    exit 0; \
	  fi; \
	  echo " [!] Discarding cached archive with an invalid checksum: $@" >&2; \
	  rm -f "$@"; \
	fi; \
	for url in $(1); do \
	  attempt=1; \
	  while test "$$attempt" -le "$(SOURCE_DOWNLOAD_ATTEMPTS)"; do \
	    tmp="$$(mktemp "$@.tmp.XXXXXX")"; \
	    echo "  > downloading $$url (attempt $$attempt/$(SOURCE_DOWNLOAD_ATTEMPTS))"; \
	    if curl $(CURL_DOWNLOAD_FLAGS) "$$url" -o "$$tmp"; then \
	      if verify_download "$$tmp"; then \
	        mv "$$tmp" "$@"; \
	        tmp=''; \
	        exit 0; \
	      fi; \
	      actual_sha256="$$(sha256sum "$$tmp" | awk '{print $$1}')"; \
	      echo " [!] Checksum mismatch from $$url: $$actual_sha256" >&2; \
	    fi; \
	    rm -f "$$tmp"; \
	    tmp=''; \
	    if test "$$attempt" -lt "$(SOURCE_DOWNLOAD_ATTEMPTS)"; then \
	      sleep "$$((attempt * 2))"; \
	    fi; \
	    attempt="$$((attempt + 1))"; \
	  done; \
	done; \
	echo " [!] ERROR: failed to download and verify $@" >&2; \
	exit 1
endef

# Re-run the recipe so a cached archive is checksum-verified before use.
force-download-check:

.PHONY: force-download-check
