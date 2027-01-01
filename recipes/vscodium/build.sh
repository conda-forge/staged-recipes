#!/usr/bin/env bash

set -euo pipefail

ELECTRON_VERSION="43.7.7"
BUILD_NODE_VERSION="22.22.1"
REMOTE_NODE_VERSION="24.22.1"

case "$( uname -s )" in
  MINGW* | MSYS* | CYGWIN* )
    OS_NAME="windows"
    ;;
  * )
    OS_NAME="linux"
    ;;
esac

if [[ "${OS_NAME}" == "windows" ]]; then
  SRC_DIR_POSIX="$( cygpath -u "${SRC_DIR}" )"
  RECIPE_DIR_POSIX="$( cygpath -u "${RECIPE_DIR}" )"
  PREFIX_POSIX="$( cygpath -u "${PREFIX}" )"
  BUILD_PREFIX_POSIX="$( cygpath -u "${BUILD_PREFIX}" )"
  LIBRARY_PREFIX_POSIX="$( cygpath -u "${LIBRARY_PREFIX:-${PREFIX}/Library}" )"
  LIBRARY_BIN_POSIX="$( cygpath -u "${LIBRARY_BIN:-${LIBRARY_PREFIX:-${PREFIX}/Library}/bin}" )"

  LOCALAPPDATA_POSIX="${SRC_DIR_POSIX}/localappdata"
  export LOCALAPPDATA="$( cygpath -w "${LOCALAPPDATA_POSIX}" )"
  mkdir -p "${LOCALAPPDATA_POSIX}"

  system_root="$( printenv SystemRoot || printenv SYSTEMROOT || true )"
  program_files="$( printenv ProgramFiles || printenv PROGRAMFILES || true )"
  program_files_x86="$( printenv 'ProgramFiles(x86)' || printenv 'PROGRAMFILES(X86)' || true )"

  ## npm prepends node_modules/.bin entries to PATH, and carrying the host PATH
  ## into the build pushes the environment block past what MSBuild's custom
  ## build steps can resolve executables in. Keep only conda, Windows, and
  ## Visual Studio prefixes.
  conda_prefixes=()
  for prefix in "${BUILD_PREFIX}" "${PREFIX}"; do
    conda_prefixes+=( "$( cygpath -w "${prefix}" | sed 's|\\$||' )" )
  done

  extra_prefixes=()
  for prefix in "${system_root}" "${program_files}" "${program_files_x86}"; do
    [[ -n "${prefix}" ]] || continue
    extra_prefixes+=( "$( cygpath -w "${prefix}" | sed 's|\\$||' )" )
  done

  matches_prefix() {
    local path_lower="$1"
    local prefix="$2"
    local prefix_lower="${prefix,,}"
    [[ "${path_lower}" == "${prefix_lower}" || "${path_lower}" == "${prefix_lower}\\"* ]]
  }

  trimmed_path=()
  add_path_entry() {
    local candidate="$1"
    local existing
    for existing in "${trimmed_path[@]}"; do
      [[ "${existing}" == "${candidate}" ]] && return
    done
    trimmed_path+=( "${candidate}" )
  }

  ## Conda's Windows path entries mix separators, which MSYS collapses to
  ## virtual paths like /bin. Rebuild them under the real prefix root instead.
  for base in "${BUILD_PREFIX_POSIX}" "${PREFIX_POSIX}"; do
    for dir in "${base}" "${base}/Library/usr/bin" "${base}/Library/bin" "${base}/Scripts" "${base}/bin" "${base}/Library/mingw-w64/bin"; do
      if [[ -d "${dir}" ]]; then
        add_path_entry "${dir}"
      fi
    done
  done

  IFS=':' read -r -a path_entries <<< "${PATH}"
  for entry in "${path_entries[@]}"; do
    [[ -n "${entry}" ]] || continue
    entry_win="$( cygpath -w "${entry}" 2>/dev/null || true )"
    entry_win="${entry_win%\\}"
    [[ -n "${entry_win}" ]] || continue
    entry_lower="${entry_win,,}"

    skip=0
    for prefix in "${conda_prefixes[@]}"; do
      if matches_prefix "${entry_lower}" "${prefix}"; then
        skip=1
        break
      fi
    done
    if [[ "${skip}" -eq 1 ]]; then
      continue
    fi

    keep=0
    for prefix in "${extra_prefixes[@]}"; do
      if matches_prefix "${entry_lower}" "${prefix}"; then
        keep=1
        break
      fi
    done
    if [[ "${keep}" -eq 1 ]]; then
      add_path_entry "${entry}"
    fi
  done

  path_length_before="${#PATH}"
  PATH="$( IFS=':'; printf '%s' "${trimmed_path[*]}" )"
  export PATH
  echo "Trimmed PATH from ${path_length_before} to ${#PATH} characters"
  if (( ${#PATH} > 4096 )); then
    echo "PATH is still too long after trimming: ${#PATH} characters" >&2
    exit 1
  fi

  export PYTHON="$( cygpath -w "${BUILD_PREFIX_POSIX}/python.exe" )"
else
  SRC_DIR_POSIX="${SRC_DIR}"
  RECIPE_DIR_POSIX="${RECIPE_DIR}"
  PREFIX_POSIX="${PREFIX}"
  BUILD_PREFIX_POSIX="${BUILD_PREFIX}"
  LIBRARY_PREFIX_POSIX="${PREFIX}"
  LIBRARY_BIN_POSIX="${PREFIX}/bin"

  export XDG_CACHE_HOME="${SRC_DIR_POSIX}/xdg-cache"
fi

VSCODIUM_DIR="${SRC_DIR_POSIX}/vscodium"
VSCODE_DIR="${VSCODIUM_DIR}/vscode"

vscode_version="${PKG_VERSION%????}"
VSCODE_COMMIT="$( jq -r --arg tag "${vscode_version}" 'select(.tag == $tag) | .commit // empty' "${VSCODIUM_DIR}/upstream/stable.json" )"
if [[ -z "${VSCODE_COMMIT}" ]]; then
  echo "No VS Code commit for tag ${vscode_version} in upstream/stable.json" >&2
  exit 1
fi

## Mirror the upstream get_repo.sh layout: vscode lives inside the VSCodium repo,
## which the overlay and helper scripts rely on (e.g. ../utils.sh).
mv "${SRC_DIR_POSIX}/vscode" "${VSCODE_DIR}"

grep -q "target=\"${ELECTRON_VERSION}\"" "${VSCODE_DIR}/.npmrc"
grep -q "target=\"${BUILD_NODE_VERSION}\"" "${VSCODE_DIR}/build/.npmrc"
grep -q "target=\"${REMOTE_NODE_VERSION}\"" "${VSCODE_DIR}/remote/.npmrc"

git init -q "${VSCODE_DIR}"
if [[ "${OS_NAME}" == "windows" ]]; then
  git -C "${VSCODE_DIR}" config core.autocrlf false
  git -C "${VSCODE_DIR}" config core.eol lf
  git -C "${VSCODE_DIR}" config core.safecrlf false
  git -C "${VSCODE_DIR}" config core.longpaths true
fi

## Upstream applies everything in patches/user/ after the shared patches, so the
## conda patches are placed there.
mkdir -p "${VSCODIUM_DIR}/patches/user"
find "${RECIPE_DIR_POSIX}/patches" -type f -name '*.patch' -exec cp -f {} "${VSCODIUM_DIR}/patches/user/" \;

## Feed the bundled extensions from declared sources instead of GitHub releases.
mkdir -p "${VSCODE_DIR}/.conda-vsix"
cp "${SRC_DIR_POSIX}/vsix-js-debug/ms-vscode.js-debug.1.140.0.vsix" "${VSCODE_DIR}/.conda-vsix/ms-vscode.js-debug.vsix"
cp "${SRC_DIR_POSIX}/vsix-js-debug-companion/ms-vscode.js-debug-companion.1.1.3.vsix" "${VSCODE_DIR}/.conda-vsix/ms-vscode.js-debug-companion.vsix"
cp "${SRC_DIR_POSIX}/vsix-js-profile-table/ms-vscode.vscode-js-profile-table.1.0.11.vsix" "${VSCODE_DIR}/.conda-vsix/ms-vscode.vscode-js-profile-table.vsix"

if [[ "${OS_NAME}" == "linux" ]]; then
  ## VS Code's postinstall rewrites CC/CXX to bare gcc/g++ for the build
  ## directory, so expose the conda compilers under those names.
  mkdir -p "${SRC_DIR_POSIX}/bin"
  cc_bin="$( command -v "${CC}" )"
  cxx_bin="$( command -v "${CXX}" )"
  ln -sf "${cc_bin}" "${SRC_DIR_POSIX}/bin/gcc"
  ln -sf "${cxx_bin}" "${SRC_DIR_POSIX}/bin/g++"
  ln -sf "${cc_bin}" "${SRC_DIR_POSIX}/bin/cc"
  ln -sf "${cxx_bin}" "${SRC_DIR_POSIX}/bin/c++"
  export PATH="${SRC_DIR_POSIX}/bin:${PATH}"
fi

seed_node_headers() {
  local include_dir="$1"
  local target="$2"

  if [[ ! -d "${include_dir}" ]]; then
    echo "Missing node headers at ${include_dir}" >&2
    exit 1
  fi

  rm -rf "${target}"
  mkdir -p "${target}/include"
  cp -r "${include_dir}" "${target}/include/node"
  printf '11\n' > "${target}/installVersion"
}

if [[ "${OS_NAME}" == "windows" ]]; then
  node_gyp_cache="${LOCALAPPDATA_POSIX}/node-gyp/Cache"
  electron_cache_root="${LOCALAPPDATA_POSIX}/electron/Cache"
  electron_zip="${SRC_DIR_POSIX}/electron-zip/electron-v${ELECTRON_VERSION}-win32-x64.zip"

  remote_node_headers="${SRC_DIR_POSIX}/headers-node-24/include/node"
  if [[ ! -d "${remote_node_headers}" ]]; then
    remote_node_headers="${BUILD_PREFIX_POSIX}/include/node"
  fi
  if [[ ! -d "${remote_node_headers}" ]]; then
    remote_node_headers="${BUILD_PREFIX_POSIX}/Library/include/node"
  fi
else
  node_gyp_cache="${XDG_CACHE_HOME}/node-gyp"
  electron_cache_root="${XDG_CACHE_HOME}/electron"
  electron_zip="${SRC_DIR_POSIX}/electron-zip/electron-v${ELECTRON_VERSION}-linux-x64.zip"
  remote_node_headers="${BUILD_PREFIX_POSIX}/include/node"
fi

seed_node_headers "${SRC_DIR_POSIX}/headers-electron/include/node" "${node_gyp_cache}/${ELECTRON_VERSION}"
seed_node_headers "${SRC_DIR_POSIX}/headers-node-22/include/node" "${node_gyp_cache}/${BUILD_NODE_VERSION}"
seed_node_headers "${remote_node_headers}" "${node_gyp_cache}/${REMOTE_NODE_VERSION}"

electron_cache_dir="${electron_cache_root}/$( printf '%s' "https://github.com/electron/electron/releases/download/v${ELECTRON_VERSION}" | sha256sum | cut -d' ' -f1 )"
mkdir -p "${electron_cache_dir}"
cp "${electron_zip}" "${electron_cache_dir}/"
cp "${VSCODE_DIR}/build/checksums/electron.txt" "${electron_cache_dir}/SHASUMS256.txt"

export APP_NAME="VSCodium"
export APP_NAME_LC="vscodium"
export ASSETS_REPOSITORY="VSCodium/vscodium"
export BINARY_NAME="codium"
export GH_REPO_PATH="VSCodium/vscodium"
export GLOBAL_DIRNAME="vscodium"
export ORG_NAME="VSCodium"
export TUNNEL_APP_NAME="codium-tunnel"
export VSCODE_QUALITY="stable"
export OS_NAME
export VSCODE_ARCH="x64"
export CI_BUILD="no"
export SHOULD_BUILD="yes"
export SHOULD_BUILD_CLI="no"
export SHOULD_BUILD_REH="no"
export SHOULD_BUILD_REH_WEB="no"
export RELEASE_VERSION="${PKG_VERSION}"
export BUILD_SOURCEVERSION="${VSCODE_COMMIT}"
export MAX_OLD_SPACE_SIZE="8192"
export NODE_OPTIONS="--max-old-space-size=${MAX_OLD_SPACE_SIZE}"
export ELECTRON_SKIP_BINARY_DOWNLOAD=1
export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1

## Native module failures are deterministic, so run npm ci once instead of
## repeating the build five times.
sed -i \
  -e 's|^for i in {1\.\.5}; do # try 5 times$|for i in {1..1}; do # try once|' \
  -e 's|^  if \[\[ \$i == 5 \]\]; then$|  if [[ $i == 1 ]]; then|' \
  "${VSCODIUM_DIR}/prepare_vscode.sh"

( cd "${VSCODIUM_DIR}" && bash build.sh )

(
  cd "${VSCODE_DIR}/cli"

  export CARGO_NET_GIT_FETCH_WITH_CLI="true"
  export VSCODE_CLI_APP_NAME="${APP_NAME_LC}"
  export VSCODE_CLI_BINARY_NAME="$( jq -r '.serverApplicationName' "${VSCODE_DIR}/product.json" )"
  export VSCODE_CLI_UPDATE_ENDPOINT="https://raw.githubusercontent.com/VSCodium/versions/refs/heads/master"
  export VSCODE_CLI_DOWNLOAD_ENDPOINT="https://github.com/VSCodium/vscodium/releases"
  export OPENSSL_NO_VENDOR="1"

  if [[ "${OS_NAME}" == "windows" ]]; then
    ## MSYS ships a coreutils link.exe that shadows the MSVC linker.
    cl_bin="$( command -v cl.exe )"
    export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER="$( cygpath -w "${cl_bin%cl.exe}link.exe" )"
    export OPENSSL_DIR="$( cygpath -w "${PREFIX_POSIX}/Library" )"
    export OPENSSL_INCLUDE_DIR="$( cygpath -w "${PREFIX_POSIX}/Library/include" )"
    export OPENSSL_LIB_DIR="$( cygpath -w "${PREFIX_POSIX}/Library/lib" )"
    export VSCODE_CLI_CFLAGS="/guard:cf /Qspectre"
    export RUSTFLAGS="-Ctarget-feature=+crt-static -Clink-args=/guard:cf -Clink-args=/CETCOMPAT"
  else
    export OPENSSL_DIR="${PREFIX_POSIX}"
  fi

  cargo build --release --locked --bin=code
)

product_json="${VSCODE_DIR}/product.json"
application_name="$( jq -r '.applicationName' "${product_json}" )"
name_short="$( jq -r '.nameShort' "${product_json}" )"
tunnel_application_name="$( jq -r '.tunnelApplicationName' "${product_json}" )"

if [[ "${OS_NAME}" == "windows" ]]; then
  release_dir="${VSCODIUM_DIR}/VSCode-win32-x64"
  mkdir -p "${release_dir}/bin"
  cp "${VSCODE_DIR}/cli/target/release/code.exe" "${release_dir}/bin/${tunnel_application_name}.exe"

  share_parent="${LIBRARY_PREFIX_POSIX}/share"
  share_dir="${share_parent}/${APP_NAME_LC}"
  mkdir -p "${share_parent}"
  rm -rf "${share_dir}"
  cp -a "${release_dir}" "${share_dir}"

  if [[ ! -f "${share_dir}/${name_short}.exe" ]]; then
    echo "Expected main executable ${name_short}.exe not found in ${share_dir}" >&2
    exit 1
  fi

  mkdir -p "${LIBRARY_BIN_POSIX}"
  launcher="${LIBRARY_BIN_POSIX}/${application_name}.cmd"
  {
    printf '@echo off\r\n'
    printf 'setlocal\r\n'
    printf 'set VSCODE_DEV=\r\n'
    printf 'set ELECTRON_RUN_AS_NODE=1\r\n'
    printf '"%%~dp0..\\share\\%s\\%s.exe" "%%~dp0..\\share\\%s\\resources\\app\\out\\cli.js" %%*\r\n' "${APP_NAME_LC}" "${name_short}" "${APP_NAME_LC}"
    printf 'IF %%ERRORLEVEL%% NEQ 0 EXIT /b %%ERRORLEVEL%%\r\n'
    printf 'endlocal\r\n'
  } > "${launcher}"

  cp "${share_dir}/bin/${tunnel_application_name}.exe" "${LIBRARY_BIN_POSIX}/${tunnel_application_name}.exe"
else
  cp "${VSCODE_DIR}/cli/target/release/code" "${VSCODIUM_DIR}/VSCode-linux-x64/bin/${TUNNEL_APP_NAME}"

  mkdir -p "${PREFIX_POSIX}/share" "${PREFIX_POSIX}/bin"
  rm -rf "${PREFIX_POSIX}/share/${APP_NAME_LC}"
  cp -a "${VSCODIUM_DIR}/VSCode-linux-x64" "${PREFIX_POSIX}/share/${APP_NAME_LC}"
  ln -sf "../share/${APP_NAME_LC}/bin/${BINARY_NAME}" "${PREFIX_POSIX}/bin/${BINARY_NAME}"
  ln -sf "../share/${APP_NAME_LC}/bin/${TUNNEL_APP_NAME}" "${PREFIX_POSIX}/bin/${TUNNEL_APP_NAME}"
fi
