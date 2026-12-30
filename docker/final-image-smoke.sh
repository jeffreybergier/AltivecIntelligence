#!/bin/bash
# Exercise installed packages against the final Make modules without Apple SDKs.
set -euo pipefail
root=${ALTIVEC_ROOT:-/altivec}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Projects provide their own JavaScript packages; no coding agents or browser.
node --version
npm --version
for tool in altivec-chooser claude codex agy pi kimi opencode playwright \
            playwright-chromium playwright-mcp wrangler webcrack prettier js-beautify; do
  if command -v "$tool" >/dev/null; then
    echo "Unexpected bundled tool: $tool" >&2
    exit 1
  fi
done
test ! -e /opt/playwright-browsers
for package in jsdom qrcode-terminal node-pty; do
  test ! -e "$(npm root -g)/$package"
done
altivec-release doctor --json
# Build-only archive paths must not override runtime home/workspace lookup.
test -z "${ALTIVEC_SDK_PROJECT_DIR:-}"
test -z "${ALTIVEC_SDK_SHARED_DIR:-}"
altivec-sdk status
for template in ios-basic mac-basic cocoa-shared cocoa-daemon daemon cli-library; do
  project="$work/$template"
  altivec-app new --template "$template" --name Example \
    --bundle-id "org.altivec.smoke.$template" --destination "$project"
  make -C "$project" ALTIVEC_ROOT="$root" test-host check-project print-config
  (cd "$project" && altivec-release check 1.0.0)
done
# Keep the website runtime check offline, without a browser or project gems.
printf 'source "https://rubygems.org"\n' > "$work/Gemfile"
(cd "$work" && bundle check)
ruby -rerb -e 'abort unless ERB.new("<%= 6 * 7 %>").result == "42"'
printf '%s\n' 'PASS: installed packages, generated projects, Make modules and website tooling (no native-device claim)'
