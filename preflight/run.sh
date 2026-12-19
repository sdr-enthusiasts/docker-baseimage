#!/usr/bin/env bash
#
# Blocking checks that run before any image in the stack is built.
#
#   preflight/run.sh
#
# Runs every executable preflight/checks/*.sh, in file name order, from the
# repository root. Each check exits non-zero to block the build. All checks run
# even after one fails, so a single run reports every problem; the script then
# exits 1 if any failed, and 0 if all passed or there are none.
#
# Put a check here when a failure it can detect cheaply would otherwise only
# surface partway through the stack, after the images before it were built and
# pushed. A check inspects the thing directly (clone a source, query an API); it
# does not build an image.
#
# The deploy and test workflows run this as the `preflight` job, which the Base
# image job needs; build_local.sh runs it before building.

set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

shopt -s nullglob
checks=(preflight/checks/*.sh)

if [[ ${#checks[@]} -eq 0 ]]; then
  echo "preflight: no checks"
  exit 0
fi

failed=()
for check in "${checks[@]}"; do
  if [[ ! -x "$check" ]]; then
    echo "preflight: ${check} is not executable" >&2
    failed+=("$check")
    continue
  fi
  echo "preflight: running ${check}"
  if "$check"; then
    echo "preflight: ${check} passed"
  else
    echo "preflight: ${check} FAILED" >&2
    failed+=("$check")
  fi
done

if [[ ${#failed[@]} -gt 0 ]]; then
  echo "preflight: ${#failed[@]} check(s) failed: ${failed[*]}" >&2
  exit 1
fi
echo "preflight: all ${#checks[@]} check(s) passed"
