#!/bin/sh
# Runs Blood with the conda environment's clang unless BLOOD_CC is already set.
libexec=$(CDPATH='' cd -- "$(dirname -- "$0")/../libexec/blood" && pwd)
: "${BLOOD_CC:=$libexec/cc}"
export BLOOD_CC
exec "$libexec/$(basename -- "$0")" "$@"
