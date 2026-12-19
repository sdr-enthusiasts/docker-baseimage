#!/usr/bin/env bash
#
# Clone an upstream source and apply this repo's patches to it.
#
#   patches/checkout.sh <name> <dest>
#
# patches/<name>/upstream holds the clone URL, optionally followed by a ref
# (branch, tag or commit) on the same line; without one the default branch is
# used. patches/<name>/*.patch are applied in file name order (number them
# 0001-, 0002-, ...) with `git apply`, which refuses a patch that does not apply
# cleanly. Any failure exits non-zero.
#
# This is the only way a patched source is fetched. The Dockerfiles call it
# during the build, and the preflight checks (preflight/checks/) call it before
# any image is built, so the check exercises exactly the clone and patches the
# build will use. A patch that upstream has since merged no longer applies, so
# it fails here too: delete it when that happens.

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: $0 <name> <dest>" >&2
  exit 2
fi

name="$1"
dest="$2"
patch_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/${name}"

if [[ ! -f "${patch_dir}/upstream" ]]; then
  echo "checkout.sh: ${patch_dir}/upstream not found" >&2
  exit 1
fi

read -r url ref <"${patch_dir}/upstream" || true
if [[ -z "${url:-}" ]]; then
  echo "checkout.sh: ${patch_dir}/upstream has no URL" >&2
  exit 1
fi

git clone --quiet "$url" "$dest"
if [[ -n "${ref:-}" ]]; then
  git -C "$dest" checkout --quiet "$ref"
fi
echo "checkout.sh: ${name} at $(git -C "$dest" rev-parse HEAD) from ${url}${ref:+ (${ref})}"

shopt -s nullglob
patches=("${patch_dir}"/*.patch)
if [[ ${#patches[@]} -eq 0 ]]; then
  # An upstream file with nothing to apply is a leftover: either add the patch
  # or delete the directory and clone directly.
  echo "checkout.sh: no patches in ${patch_dir}" >&2
  exit 1
fi

for patch in "${patches[@]}"; do
  if ! git -C "$dest" apply --verbose "$patch"; then
    echo "checkout.sh: $(basename -- "$patch") does not apply cleanly to ${name}" >&2
    exit 1
  fi
done
