#!/usr/bin/env bash
set -euxo pipefail

# meto-azspice is the PSyclone transformation set upstream builds with for
# GNU (a symlink to meto-ex1a): it adds the OpenMP directives to the PSy layer.
apps=(gungho_model transport shallow_water)

for app in "${apps[@]}"; do
  bash "${RECIPE_DIR}/build_lfric.sh" "${app}" meto-azspice
done

mkdir -p "${PREFIX}/bin"
for app in "${apps[@]}"; do
  cp "${SRC_DIR}/stage/${app}/bin/${app}" "${PREFIX}/bin/"
  # The canned configuration (namelist, iodef.xml, mesh) each app's README
  # runs from the command line. Their relative paths into
  # ../../lfric_atm/metadata are kept by installing under the same layout;
  # that metadata comes from lfric-xios-metadata.
  mkdir -p "${PREFIX}/share/lfric/applications/${app}"
  cp -R "${SRC_DIR}/lfric_apps/applications/${app}/example" "${PREFIX}/share/lfric/applications/${app}/"
done
