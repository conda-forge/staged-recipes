#!/usr/bin/env bash
set -euxo pipefail

scons install-cli \
    PREFIX="${PREFIX}" \
    --without-gui \
    --jobs "${CPU_COUNT}"
