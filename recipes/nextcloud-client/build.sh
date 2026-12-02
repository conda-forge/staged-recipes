set -eu

cmake -B build -G Ninja \
    ${CMAKE_ARGS:-} \
    -DBUILD_TESTING=OFF \
    -DBUILD_SHELL_INTEGRATION=OFF \
    -DBUILD_SHELL_INTEGRATION_ICONS=OFF
cmake --build build
cmake --install build

# macOS: the GUI installs as nextcloud.app at the prefix root. Move it to
# Applications/, normalize the Info.plist icon key (upstream's template
# writes Nextcloud-macOS.icns), and leave a bin/ shim so `nextcloud`
# stays on PATH.
if [ -d "${PREFIX}/nextcloud.app" ]; then
    app="${PREFIX}/Applications/Nextcloud.app"
    mkdir -p "${PREFIX}/Applications"
    mv "${PREFIX}/nextcloud.app" "${app}"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string Nextcloud-macOS" "${app}/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile Nextcloud-macOS" "${app}/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Add :CFBundleName string Nextcloud" "${app}/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Set :CFBundleName Nextcloud" "${app}/Contents/Info.plist"
    printf '#!/bin/sh\nexec "$(dirname "$0")/../Applications/Nextcloud.app/Contents/MacOS/nextcloud" "$@"\n' > "${PREFIX}/bin/nextcloud"
    chmod 755 "${PREFIX}/bin/nextcloud"
fi
