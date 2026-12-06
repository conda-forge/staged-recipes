#!/usr/bin/env bash
set -euo pipefail

# Post-quantum support is only compiled in with Swift >= 6.2 (Xcode 26). If the
# default Xcode is older, switch to an installed Xcode 26 if there is one.
if ! swift --version 2>&1 | grep -Eq 'Swift version (6\.([2-9]|[1-9][0-9])|[7-9]\.)'; then
  for xcode in $(ls -d /Applications/Xcode_26*.app /Applications/Xcode-26*.app 2>/dev/null | sort -rV); do
    export DEVELOPER_DIR="${xcode}/Contents/Developer"
    break
  done
fi
swift --version
if ! swift --version 2>&1 | grep -Eq 'Swift version (6\.([2-9]|[1-9][0-9])|[7-9]\.)'; then
  echo "Swift >= 6.2 (Xcode 26) is required" >&2
  exit 1
fi

# Use the macOS SDK of the selected Xcode, not one set by the conda environment.
unset SDKROOT

swift build -c release --disable-sandbox
install -d "${PREFIX}/bin"
install "$(swift build -c release --disable-sandbox --show-bin-path)/age-plugin-se" "${PREFIX}/bin/"

install -d "${PREFIX}/share/man/man1"
sed "s/@VERSION@/${PKG_VERSION}/g" Documentation/age-plugin-se.1.scd | scdoc > "${PREFIX}/share/man/man1/age-plugin-se.1"
