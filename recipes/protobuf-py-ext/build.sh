#!/usr/bin/env bash
set -euxo pipefail

cd packages/protobuf-py-ext
cargo-bundle-licenses --format yaml --output "${SRC_DIR}/THIRDPARTY.yml"
${PYTHON} -m pip install . -vv
