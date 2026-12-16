# Next Debian Release Migration

Tracks moving the SDR-E images onto the next Debian release while the current
stable release keeps shipping. Stable is currently **trixie**; the next release
is currently **forky**. Update this file whenever an image changes status. When
the next release becomes stable, reset the tables for the release after it.

## Tag naming

| Image kind                       | Stable tag                           | Next-release tag                        |
| -------------------------------- | ------------------------------------ | --------------------------------------- |
| Base images (`docker-baseimage`) | `:<tag>`                             | `:<codename>-<tag>`, e.g. `forky-base`  |
| Child images, latest             | `:latest`                            | `:next`                                 |
| Child images, other tags         | `:<tag>`                             | `:next-<tag>`, e.g. `next-telegraf`     |
| Child images, per-build          | `:latest-build-N` / `:<tag>-build-N` | `:next-build-N` / `:next-<tag>-build-N` |

- Base images for the next release are built from `forky/` by
  `.github/workflows/deploy_ghcr_forky.yml`.
- Child images use the codename-free `next` tag so the tag users pin to does not
  change from one Debian release to the next.

## Status values

| Status        | Meaning                                                                                  |
| ------------- | ---------------------------------------------------------------------------------------- |
| not started   | Not yet test-built on the next release                                                   |
| builds        | Test-built unchanged on the next release (local, amd64 only)                             |
| fix tested    | Needs a Dockerfile change; change tested locally on the next release, not yet merged     |
| merged        | Deploy accepts the base variant and builds on stable and next; `:next` not yet published |
| blocked       | Cannot build on the next release without upstream work; not moved                        |
| moved         | Deploy accepts the base variant input, builds on stable and next, `:next` is published   |
| not migrating | Deferred or deliberately left on stable only                                             |

## Base images

All published for amd64, arm64 and armv7 by `deploy_ghcr_forky.yml`.

| Image                 | Status    | Changes in `forky/` versus stable                                                              |
| --------------------- | --------- | ---------------------------------------------------------------------------------------------- |
| `base`                | published | `python3-pkg-resources` dropped (removed in setuptools 82); CMake 4 flag for SoapyRTLSDR 0.3.3 |
| `mlatclient`          | published | none                                                                                           |
| `planefence_base`     | published | none                                                                                           |
| `soapy-full`          | published | none                                                                                           |
| `wreadsb`             | published | none                                                                                           |
| `acars-decoder-soapy` | published | `libxml2` runtime package renamed to `libxml2-16`                                              |
| `dump978-full`        | published | Boost 1.83 to 1.92; `libboost-system` dropped (removed in Boost 1.89)                          |

Consumer impact: `pkg_resources` no longer exists on the next release, and Python
moves from 3.13 to 3.14.

## Children of `:base`

Triggered by `trigger_build_base` in `deploy_ghcr.yml`, and, for the merged
repos, with `base_variant=forky` by the same job in `deploy_ghcr_forky.yml`.
Each merged change bumps `sdre.yml` to `6fe78a4` and adds the `base_variant`
input.

First Deploy (forky) run, 2026-10-25: every `:latest` and every stable base tag
kept its exact digest, and 14 of 15 images (reversewebproxy publishes both
`docker-reversewebproxy` and `webproxy`) gained a `:next` whose
`/etc/os-release` reads `Debian GNU/Linux forky/sid` on every published
platform (41 of 41). browser-screenshot-service failed on linux/arm/v7.

| Repo                       | Status | Notes                                                                                                                                                        |
| -------------------------- | ------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| docker-acarshub            | moved  | GitHub release job skipped for base variant builds                                                                                                           |
| docker-beast-splitter      | moved  | Boost 1.87+ port applied at build time only where needed (`patches/beast-splitter-boost-1.87.patch`)                                                         |
| docker-flightradar24       | moved  |                                                                                                                                                              |
| docker-adsbhub             | moved  | Also adds the missing update-flakes workflow and updates `flake.lock`; needs a `PAT` repo secret                                                             |
| docker-planefinder         | moved  |                                                                                                                                                              |
| acars_router               | moved  | Branch made in a separate worktree; the local checkout has uncommitted work                                                                                  |
| airspy_adsb                | moved  |                                                                                                                                                              |
| docker-reversewebproxy     | moved  | goaccess apt repo only on bookworm; Debian's goaccess otherwise                                                                                              |
| docker-radar1090           | moved  | GCC 16 `-Wunused-but-set-variable` with `-Werror`; built with `-Wno-error=unused-but-set-variable`                                                           |
| docker-shipfeeder          | moved  | `t64` package names for everything after bookworm; `qemu-arm-static` symlink for qemu 11                                                                     |
| docker-aprs-tracker        | moved  | Also fixes triggered deploys building on the stale `:base-test-pr` image                                                                                     |
| docker-vesselalert         | moved  |                                                                                                                                                              |
| docker-telegraf-adsb       | moved  |                                                                                                                                                              |
| docker-api2sbs             | moved  |                                                                                                                                                              |
| docker-virtualradarserver  | moved  | Deploy (`deploy-main.yml`) moved to `sdre.yml`, still publishing `ghcr.io/sdr-enthusiasts/vrs`; `mono-complete` installs on forky for amd64, arm64 and armhf |
| browser-screenshot-service | moved  | Forky's chromium has no armhf build, so `:next` is amd64 and arm64 only (sdr-enthusiasts/browser-screenshot-service#219)                                     |
| docker-skystats            | merged | New repo; built on `forky-base` locally (amd64) and passes the s6 checks                                                                                     |

## Other trigger groups

Swept 2026-10-25: each repo's `origin/main` built locally (amd64) on the stable
base images as written, and on the forky base images through the merged
`apply-base-variant.sh`, including the telegraf variants (`dockerfile_changes`).
For images that build on forky, every package they install was checked for an
arm64 (and, where published, armhf) build in forky; none is missing.

Second Deploy (forky) run, 2026-10-25, with every trigger group: all 45 stable
tags checked (`:latest`, `telegraf` and the stable base tags) kept their exact
digests; 29 `:next`/`:next-telegraf` tags were published or refreshed, and all
79 of their platform images report `Debian GNU/Linux forky/sid`.

Third Deploy (forky) run, 2026-10-25, after unblocking beast-splitter, piaware
and tar1090: a tar1090-only dispatch first proved the tar1090 -> ultrafeeder
chain (both built and published `:next` and `:next-telegraf` on forky). The full
run then left all 45 stable tags at their exact digests, published 6 new and
refreshed 29 `:next`/`:next-telegraf` tags, and all 97 platform images report
`Debian GNU/Linux forky/sid`.

Fourth Deploy (forky) run, 2026-11-08, after moving docker-virtualradarserver
and docker-rtlsdrairband: all 21 base image builds and all 32 dispatched child
deploys (111 build jobs, including the tar1090 -> ultrafeeder chain) succeeded.
`vrs:next` (amd64, arm64, arm/v7) and `docker-rtlsdrairband:next` (amd64, arm64)
were published for the first time and report `Debian GNU/Linux forky/sid`. Every
arm/v7 build ran natively; none needed the `sdre.yml` QEMU fallback.

| Repo                     | Triggered by          | Status | Notes                                                                                                                                                                                                        |
| ------------------------ | --------------------- | ------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| docker-acarsdec          | `acars-decoder-soapy` | moved  | Needs `base_variant_exclude: acars-bridge`                                                                                                                                                                   |
| docker-dumpvdl2          | `acars-decoder-soapy` | moved  | Needs `base_variant_exclude: acars-bridge`                                                                                                                                                                   |
| docker-dumphfdl          | `acars-decoder-soapy` | moved  | `libconfig++` runtime name via `runtime_pkg`; glib `t64` and the `devel` branch for everything after bookworm                                                                                                |
| docker-hfdlobserver      | `acars-decoder-soapy` | moved  | `libconfig++` and `libxml2` runtime names via `runtime_pkg`; glib `t64` after bookworm                                                                                                                       |
| docker-rtlsdrairband     | `acars-decoder-soapy` | moved  | `icecast2` (2.5.0) from unstable only where the release lacks it; `libxml2`/`libtecla` via `runtime_pkg`; curl/ncurses names after bookworm; bladeRF `-Wno-error=discarded-qualifiers` (glibc 2.43 `strstr`) |
| docker-xng               | `soapy-full`          | moved  |                                                                                                                                                                                                              |
| docker-planefence        | `planefence_base`     | moved  |                                                                                                                                                                                                              |
| docker-airnavradar       | `wreadsb`             | moved  | armhf `t64` names after bookworm; `qemu-arm-static` symlink for qemu 11 (before the `rbfeeder` check)                                                                                                        |
| docker-radarvirtuel      | `wreadsb`             | moved  |                                                                                                                                                                                                              |
| docker-tar1090           | `wreadsb`             | moved  | `collectd-core` from unstable only where the release lacks it (RC bug #1128534)                                                                                                                              |
| docker-sdrplay-beast1090 | `wreadsb`             | moved  | GCC 15+ `-Wunterminated-string-initialization` with `-Werror`: `EXTRACFLAGS=-Wno-...`; `calloc` fix after bookworm                                                                                           |
| docker-sdrmap            | `wreadsb`             | moved  |                                                                                                                                                                                                              |
| docker-opensky-network   | `wreadsb`             | moved  |                                                                                                                                                                                                              |
| docker-dump978           | `dump978-full`        | moved  | `setcap` needs `libcap2-bin` installed explicitly; both `latest` and `telegraf` builds                                                                                                                       |
| docker-piaware           | `dump978-full`        | moved  | Same beast-splitter patch, tcl-tls rebuild after bookworm, `c_rehash` via `openssl rehash -compat`                                                                                                           |
| docker-adsb-ultrafeeder  | child of tar1090      | moved  | Dispatched by tar1090 with `base_variant`; builds on `docker-tar1090:next` / `:next-telegraf`                                                                                                                |

docker-rtlsdrairband builds `FROM soapy-full` but is triggered with the
`acars-decoder-soapy` group. docker-sdrplay-beast1090 has a build stage on
`base` and a final stage on `wreadsb`. docker-acars2pos builds on `base` but is
a personal fork and out of scope.

## arm/v7 support

What is actually published, read from each tag's manifest list on ghcr.io
(`docker buildx imagetools inspect ghcr.io/sdr-enthusiasts/<image>:<tag>`), not
from the workflows. Updated as images move; last checked 2026-11-08, after the
fourth Deploy (forky) run.

- Base images: every stable tag and every `forky-*` tag is published for amd64,
  arm64 and arm/v7.
- Stable: 26 of 34 child images ship arm/v7.
- Next: all 34 child images publish `:next`; 25 ship arm/v7. Every `:next`
  matches its `:latest` except browser-screenshot-service, where Debian dropped
  armhf for a package the image needs (see Decisions).
- Every child of `soapy-full` and `acars-decoder-soapy` already skips arm/v7 on
  stable, while those two base images still build it.

| Image                      | Stable `:latest` arm/v7 | Next `:next` arm/v7 | Notes                                            |
| -------------------------- | ----------------------- | ------------------- | ------------------------------------------------ |
| docker-acarshub            | no                      | no                  | Never built for arm/v7                           |
| docker-flightradar24       | yes                     | yes                 |                                                  |
| docker-adsbhub             | yes                     | yes                 |                                                  |
| docker-planefinder         | yes                     | yes                 |                                                  |
| acars_router               | yes                     | yes                 |                                                  |
| airspy_adsb                | yes                     | yes                 |                                                  |
| docker-reversewebproxy     | yes                     | yes                 |                                                  |
| webproxy                   | yes                     | yes                 | Second image published by docker-reversewebproxy |
| docker-radar1090           | yes                     | yes                 |                                                  |
| docker-shipfeeder          | yes                     | yes                 |                                                  |
| docker-aprs-tracker        | yes                     | yes                 |                                                  |
| docker-vesselalert         | yes                     | yes                 |                                                  |
| docker-telegraf-adsb       | yes                     | yes                 |                                                  |
| docker-api2sbs             | yes                     | yes                 |                                                  |
| browser-screenshot-service | yes                     | dropped             | Forky's chromium has no armhf build              |
| docker-acarsdec            | no                      | no                  |                                                  |
| docker-dumpvdl2            | no                      | no                  |                                                  |
| docker-dumphfdl            | no                      | no                  |                                                  |
| docker-hfdlobserver        | no                      | no                  |                                                  |
| docker-xng                 | no                      | no                  |                                                  |
| docker-sdrplay-beast1090   | no                      | no                  |                                                  |
| docker-planefence          | yes                     | yes                 |                                                  |
| docker-airnavradar         | yes                     | yes                 |                                                  |
| docker-radarbox            | yes                     | yes                 | Legacy image published by docker-airnavradar     |
| docker-radarvirtuel        | yes                     | yes                 |                                                  |
| docker-sdrmap              | yes                     | yes                 |                                                  |
| docker-opensky-network     | yes                     | yes                 |                                                  |
| docker-dump978             | yes                     | yes                 | `telegraf` / `next-telegraf`: yes / yes          |
| docker-beast-splitter      | yes                     | yes                 |                                                  |
| vrs                        | yes                     | yes                 |                                                  |
| docker-rtlsdrairband       | no                      | no                  |                                                  |
| docker-tar1090             | yes                     | yes                 | `telegraf` / `next-telegraf`: yes / yes          |
| docker-piaware             | yes                     | yes                 |                                                  |
| docker-adsb-ultrafeeder    | yes                     | yes                 | `telegraf` / `next-telegraf`: yes / yes          |

## Infrastructure

- [x] `forky/` Dockerfiles and `build_local.sh forky`
- [x] `deploy_ghcr_forky.yml` builds and publishes the `forky-*` base images
- [x] `common-github-workflows` `sdre.yml`: base variant input (see design below),
      merged in sdr-enthusiasts/common-github-workflows#206 as `6fe78a4`
- [x] Child repos: bump the `sdre.yml` pin and expose the base variant input on `workflow_dispatch` (all 14 migrated `:base` children merged)
- [x] `dispatch-and-capture`: optional input that forwards the base variant only when set
- [x] `deploy_ghcr_forky.yml`: codename defined in one place (the `variant` job); every trigger group and the
      monitor copied from `deploy_ghcr.yml` with the base variant set
- [ ] User-facing documentation of the `forky-*` and `next` tags

## Design: base variant input in `sdre.yml`

Blank (the default) keeps today's behaviour exactly. When set to a codename such
as `forky`, the reusable workflow:

1. Applies `dockerfile_changes` first, unchanged. Feature toggles such as
   `##telegraf##/` and `FROM` swaps such as `docker-tar1090:latest` to
   `docker-tar1090:telegraf` keep working.
2. Applies the `build_baseimage_url` test redirect second, unchanged.
3. Rewrites image references last, so it composes with whatever steps 1 and 2
   produced. Only `ghcr.io/sdr-enthusiasts/...` references in `FROM`,
   `COPY --from=` and `RUN --mount=...,from=` are touched:
   - `docker-baseimage:<tag>` becomes `docker-baseimage:<codename>-<tag>`, so
     `:base-test-pr` becomes `:forky-base-test-pr`.
   - any other SDR-E image follows the child rule: `:latest` becomes `:next`,
     `:<tag>` becomes `:next-<tag>`.
   - images listed in `base_variant_exclude` are left as written, for images
     that do not depend on the Debian release.
4. Fails if any rewritten reference does not exist in the registry, if a
   reference is pinned by digest, or if there is no SDR-E reference at all, so a
   next build can never silently fall back to a stable image.
5. Publishes `:next` instead of `:latest`, `:next-<tag>` instead of `:<tag>`.

The value is validated as a bare lowercase codename. The rules live in
`.github/actions/apply-base-variant/apply-base-variant.sh` in
common-github-workflows.

Dependencies this surfaced in later trigger groups:

- docker-acarsdec and docker-dumpvdl2 copy a binary from `acars-bridge`, a static
  binary in a `FROM scratch` image. Their next build needs
  `base_variant_exclude: acars-bridge`.
- docker-adsb-ultrafeeder builds `FROM docker-tar1090`, so it cannot build on
  the next release until docker-tar1090 publishes `:next` (and `:next-telegraf`
  for its telegraf build).

## Pre-existing issues found

- `deploy_ghcr.yml`: `acars-decoder-soapy` waits for `wreadsb` but builds `FROM`
  `soapy-full`. Fixed in `deploy_ghcr_forky.yml` only.
- `Dockerfile.dump978-full` (all variants): the `deduplicate.sh` calls point at
  `libboost-*1.74.0` doc directories that no longer exist, so they do nothing.
  Fixed in sdr-enthusiasts/docker-baseimage#545 (1.83.0 on stable, 1.92.0 on
  forky); `deduplicate.sh` now fails on a missing directory.
- The `*-test-pr` base image tags are no longer published by any workflow in this
  repo (last built 2026-06-13), so child `use_test_image` runs build against
  stale images.
- Unanchored test redirects: docker-telegraf-adsb uses `base/base-test-pr`
  (matches any `base`, including `database`); docker-tar1090 uses
  `wreadsb/wreadsb-test-pr`.
- docker-planefence's `build_baseimage_url` replaces a tag with itself, so it
  does nothing.
- docker-piaware's Dockerfile labels its Boost packages as tcllauncher
  dependencies; tcllauncher does not use Boost. They are for the beast-splitter,
  dump978 and faup978 binaries.
- docker-beast-splitter, docker-reversewebproxy and docker-shipfeeder choose
  packages with `if codename == trixie ... else <bookworm>`, which sends every
  new release down the bookworm path.

## Decisions

- Base images use the codename prefix (`forky-<tag>`); child images use `next`
  and `next-<tag>`.
- Images that cannot build on the next release are marked blocked and left on
  stable; they are dealt with later.
- A `:next` build may drop linux/arm/v7 when Debian has dropped armhf for a
  package the image needs. Stable keeps arm/v7: the child's deploy sets
  `platform_linux_arm32v7_enabled: ${{ github.event.inputs.base_variant == '' }}`.
  Applied to: browser-screenshot-service (chromium).
- Codename checks keep a bookworm branch but test for it explicitly:
  `if codename == bookworm ... else <current packages>`, so new releases take the
  current path.
- docker-acars2pos is out of scope.
- Base variant input name: `base_variant` (blank means stable).
- An upstream project that does not build on the next release can be patched at
  build time, but only where needed: the patch is applied when the source still
  has the problem and the build environment lacks what it needs (e.g.
  beast-splitter: source uses `io_service` and Boost has no `io_service.hpp`).
  Stable builds upstream unchanged, the patch retires itself once upstream is
  fixed, and a partial upstream change makes `git apply` fail loudly.
- A package Debian removed from the next release (but still ships in unstable)
  can be installed from unstable, only where the release has no candidate: add
  unstable with a priority-1 pin, install just that package, then remove the
  source again (tar1090: `collectd-core`). Stable is unchanged and the fallback
  stops applying once the release ships the package again.
- Runtime library packages that Debian renames each release (soname bumps, e.g.
  `libconfig++11`/`libconfig++15`, `libxml2`/`libxml2-16`) are not named in
  Dockerfiles. A `runtime_pkg` helper resolves the one the unversioned `-dev`
  package depends on (`apt-cache depends --recurse`) after `apt-get update`, and
  fails the build if nothing matches.

## End of a cycle

When the next release becomes stable and the images are trusted:

1. Move the `forky/` Dockerfiles to the repo root and retire `forky/`; change the
   codename in `deploy_ghcr_forky.yml`'s `variant` job for the following release.
2. Stop publishing `forky-*`. Child `:next` stops updating until the following
   release starts, then points at it again; the tag name never changes.
3. Optionally delete the old `forky-*` versions from ghcr.io (see below).
4. Reset this file for the following release.

Deleting from ghcr.io: a container "version" is one image digest, and deleting it
removes every tag on that digest. GitHub allows deleting a version of a public
package only if that version has 5,000 downloads or fewer; above that it needs
GitHub Support. Deletion works from the package's "Manage versions" page, the
REST API
(`DELETE /orgs/sdr-enthusiasts/packages/container/docker-baseimage/versions/{id}`,
classic token with `delete:packages`), or a workflow whose `GITHUB_TOKEN` has
admin on the package. Deleted versions can be restored for 30 days.
