# Altivec Intelligence 3: build from the host

## Contract

Run editors and assistants on the host. Compose runs builds, tests and SDK
management, without installing or updating an assistant, creating project
instructions on startup, or providing a browser. Keep the two Apple toolchains,
prebuilt libraries (including standalone SDL2 and SDL2_gfx), signing tools,
Ruby/Bundler, Node.js, npm and the offline Altivec CLIs. Applications own their
JavaScript packages, browser installations and gems.

## Migrating from 2.x

- Replace `docker compose run --rm altivec-intelligence` with
  `docker compose run --rm altivec "bash"` for a shell, or pass a build command
  instead of `bash`. Remove the service that starts `altivec-chooser`.
  The **image** is still named `altivec-intelligence`.
- Use `templates/compose.yml` for a new app. Compare existing services by hand;
  don't overwrite project-specific volumes, commands or profiles. Keep SDK
  volumes and archive locations. The shared `~/.altivec` mount still exposes
  files such as signing identities and SSH settings; only mount it in trusted
  environments. No host configuration is deleted by this upgrade.
- Use a project manifest and lockfile instead of relying on global npm tools
  such as Wrangler, JSDOM or Prettier. Browser tests need their own browser and
  test runner. `altivec-app new` still generates project-specific `AGENTS.md`.
- Pin `ALTIVEC_IMAGE=ghcr.io/jeffreybergier/altivec-intelligence:v2.0.14`
  where supported (or set the image explicitly) until a dependent workflow has
  migrated. That version predates the standalone SDL libraries.

## Acceptance

Both Compose templates must match. The repository needs only its build service;
generated apps retain the build and SDK services. Test the final image offline:
check the retained runtimes, reject retired tools, generate all six project
families, and verify their host checks. Validate SDK installation separately,
including cross-builds, the six Apple slices, and SDK-free image contents.
Publish only after local validation; check both Linux image architectures and
the release asset checksums. No downstream repository changes in this release.
