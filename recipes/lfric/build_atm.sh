#!/usr/bin/env bash
set -euxo pipefail

# meto-azspice is the PSyclone transformation set upstream builds with for
# GNU (a symlink to meto-ex1a): OpenMP in the PSy layer, plus the transmute
# scripts that add OpenMP to the boundary layer, gravity-wave drag and cloud
# schemes.
bash "${RECIPE_DIR}/build_lfric.sh" lfric_atm meto-azspice

mkdir -p "${PREFIX}/bin" "${PREFIX}/share/lfric/applications/lfric_atm"
cp "${SRC_DIR}/stage/lfric_atm/bin/lfric_atm" "${PREFIX}/bin/"
# The canned single-column (BOMEX) configuration. Its iodef.xml includes
# ../metadata/*.xml, which lfric-xios-metadata installs alongside.
cp -R "${SRC_DIR}/lfric_apps/applications/lfric_atm/example" "${PREFIX}/share/lfric/applications/lfric_atm/"
