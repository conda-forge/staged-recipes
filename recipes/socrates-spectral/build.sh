#!/bin/bash
set -euo pipefail

# Upstream has no build; keep its <case>/<spectral file> layout, which is what
# lfric_apps rose-stem apps expect.
mkdir -p "${PREFIX}/share/socrates-spectral"
cp -R ga9_solar_var gj1214b hd209458b k2_18b proxb thai "${PREFIX}/share/socrates-spectral/"

mkdir -p "${PREFIX}/etc/conda/activate.d" "${PREFIX}/etc/conda/deactivate.d"
cp "${RECIPE_DIR}/activate.sh" "${PREFIX}/etc/conda/activate.d/socrates-spectral.sh"
cp "${RECIPE_DIR}/deactivate.sh" "${PREFIX}/etc/conda/deactivate.d/socrates-spectral.sh"
