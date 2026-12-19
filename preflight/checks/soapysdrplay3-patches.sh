#!/usr/bin/env bash
#
# The SoapySDRPlay3 patches still apply to upstream.
#
# soapy-full clones SoapySDRPlay3 and applies patches/SoapySDRPlay3/ through
# patches/checkout.sh. Do the same here, so a patch that upstream has broken (or
# merged) stops the stack before base is built, rather than failing soapy-full
# after base, mlatclient and planefence_base have already been pushed.

set -euo pipefail

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

patches/checkout.sh SoapySDRPlay3 "${work}/SoapySDRPlay3"
