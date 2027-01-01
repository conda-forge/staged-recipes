#!/usr/bin/env bash
set -euxo pipefail

# On macOS Stellarium's CMakeLists.txt forces CMAKE_INSTALL_PREFIX into a
# Stellarium.app bundle. Its PKGSRC mode keeps the standard Unix prefix layout
# (bin/, share/stellarium) so the package installs into $PREFIX like any other
# conda package.
if [[ "${target_platform}" == osx-* ]]; then
    export PKGSRC_PREFIX="${PREFIX}"
fi

# Stellarium pulls some deps through CPM (a FetchContent wrapper).
# The sources are already provided as extra `source:` entries in recipe.yaml.
# CPM_<NAME>_SOURCE points CPM at them, and FETCHCONTENT_FULLY_DISCONNECTED
# makes sure nothing is downloaded during the build.
cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DCMAKE_PREFIX_PATH="${PREFIX}" \
    -DSTELLARIUM_RELEASE_BUILD=ON \
    -DENABLE_QT6=ON \
    -DENABLE_TESTING=OFF \
    -DENABLE_CCACHE=OFF \
    -DENABLE_SPEECH=OFF \
    -DENABLE_GPS=ON \
    -DENABLE_SHOWMYSKY=ON \
    -DENABLE_XLSX=ON \
    -DENABLE_INDI=ON \
    -DPREFER_SYSTEM_INDILIB=OFF \
    -DSCM_SHOULD_ENABLE_CONVERTER=OFF \
    -DUSE_SYSTEM_ZLIB=ON \
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    -DCPM_ShowMySky-Qt6_SOURCE="${SRC_DIR}/vendor/calcmysky" \
    -DCPM_QXlsxQt6_SOURCE="${SRC_DIR}/vendor/qxlsx" \
    -DCPM_md4c_SOURCE="${SRC_DIR}/vendor/md4c" \
    -DCPM_indiclient_SOURCE="${SRC_DIR}/vendor/indi"

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
