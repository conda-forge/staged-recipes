#!/usr/bin/env bash
set -euxo pipefail

cd "${SRC_DIR}"

rm -rf "${SRC_DIR}/library_licenses"
mkdir -p "${SRC_DIR}/library_licenses"

go build \
    -trimpath \
    -ldflags "${GO_LDFLAGS}" \
    -o "${PREFIX}/bin/${PKG_NAME}" \
    .

go-licenses save . \
    --save_path "${SRC_DIR}/library_licenses" \
    --force \
    --ignore github.com/betterleaks/betterleaks/v2
