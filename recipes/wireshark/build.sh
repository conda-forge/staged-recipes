#!/usr/bin/env bash
set -euxo pipefail

cmake -G Ninja -S . -B build ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DENABLE_WERROR=OFF \
    -DDUMPCAP_INSTALL_OPTION=normal \
    -DENABLE_CAP=OFF \
    -DENABLE_APPLICATION_BUNDLE=OFF \
    -DHAVE_LINUX_IF_BONDING_H=OFF \
    -DHAVE_LINUX_SOCKIOS_H=OFF \
    -DENABLE_KERBEROS=ON

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build

# On macOS the GUI target is always a MACOSX_BUNDLE, so cmake installs it as
# bin/wireshark.app/Contents/MacOS/wireshark. Expose it as bin/wireshark.
if [[ "${target_platform}" == osx-* && -d "${PREFIX}/bin/wireshark.app" ]]; then
    ln -sf wireshark.app/Contents/MacOS/wireshark "${PREFIX}/bin/wireshark"
fi

# Install menuinst shortcut metadata (application menu / Dock entry).
mkdir -p "${PREFIX}/Menu"
cp "${RECIPE_DIR}/menu.json" "${PREFIX}/Menu/wireshark_menu.json"
if [[ "${target_platform}" == osx-* ]]; then
    cp "${SRC_DIR}/packaging/macosx/Wireshark.icns" "${PREFIX}/Menu/wireshark.icns"
else
    cp "${SRC_DIR}/resources/icons/wsicon256.png" "${PREFIX}/Menu/wireshark.png"
fi
