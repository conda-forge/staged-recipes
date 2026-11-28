#!/usr/bin/env bash
set -euxo pipefail

bash "${RECIPE_DIR}/build_lfric.sh" mesh_tools

mkdir -p "${PREFIX}/bin" "${PREFIX}/share/lfric/mesh_tools"
cp "${SRC_DIR}/stage/mesh_tools/bin/"* "${PREFIX}/bin/"
# The example namelists the test (and a new user) start from.
cp -R "${SRC_DIR}/lfric_core/mesh_tools/example" "${PREFIX}/share/lfric/mesh_tools/"
