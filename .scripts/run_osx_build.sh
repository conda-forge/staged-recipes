#!/usr/bin/env bash

set -xeo pipefail

source .scripts/logging_utils.sh

( startgroup "Provisioning build tools" ) 2> /dev/null

MINIFORGE_HOME=${MINIFORGE_HOME:-${HOME}/miniforge3}
MINIFORGE_HOME=${MINIFORGE_HOME%/} # remove trailing slash
export CONDA_BLD_PATH="${CONDA_BLD_PATH:-${MINIFORGE_HOME}/conda-bld}"

arch=$(uname -m)
if [[ "${arch}" == "x86_64" ]]; then
  arch="64"
fi

if command -v pixi >/dev/null 2>&1; then
  pixi_exe="pixi"
  echo "Found pixi in PATH"
else
  # Keep the version and checksums in sync with run_win_build.bat
  PIXI_VERSION="0.86.0-0"
  if [[ "${arch}" == "arm64" ]]; then
    PIXI_SHA256="2aaded20a18add4b9eb567fb1416a280cff548ae423d3127e7a073c1ac544442"
  else
    PIXI_SHA256="eab062cdb2de4c77b0d68c494b6734bee06126097fdc5797f6f65cea0a8ba587"
  fi
  PIXI_URL="https://github.com/conda-forge/micromamba-pixi-releases/releases/download/pixi-${PIXI_VERSION}/pixi-osx-${arch}"
  echo "Downloading pixi ${PIXI_VERSION}"
  pixi_exe="$(mktemp -d)/pixi"
  curl --fail --retry 5 --retry-delay 5 -L -o "${pixi_exe}" "${PIXI_URL}"
  echo "${PIXI_SHA256} *${pixi_exe}" | shasum -a 256 -c
  chmod +x "${pixi_exe}"
fi

# Install from a copy of the workspace restricted to the target platform,
# so that only the `build` env for this platform gets solved.
mkdir -p "${MINIFORGE_HOME}"
cp pixi.toml LICENSE.txt "${MINIFORGE_HOME}/"
sed -i.bak -E "s/^platforms = .*/platforms = [\"osx-${arch}\"]/" "${MINIFORGE_HOME}/pixi.toml"
echo "Creating environment"
"${pixi_exe}" install --manifest-path "${MINIFORGE_HOME}/pixi.toml" --environment build
"${pixi_exe}" list --manifest-path "${MINIFORGE_HOME}/pixi.toml" --environment build
echo "Activating environment"
eval "$("${pixi_exe}" shell-hook --manifest-path "${MINIFORGE_HOME}/pixi.toml" --environment build)"

( endgroup "Provisioning build tools" ) 2> /dev/null

( startgroup "Configuring conda" ) 2> /dev/null

export CONDA_ALWAYS_YES=1
export CONDA_SHOW_CHANNEL_URLS=1

echo -e "\n\nSetting up the condarc and mangling the compiler."
setup_conda_rc ./ ./recipes ./.ci_support/${CONFIG}.yaml
if [[ "${CI:-}" != "" ]]; then
  mangle_compiler ./ ./recipes .ci_support/${CONFIG}.yaml
fi

if [[ "${CI:-}" != "" ]]; then
  echo -e "\n\nMangling homebrew in the CI to avoid conflicts."
  /usr/bin/sudo mangle_homebrew
  /usr/bin/sudo -k
else
  echo -e "\n\nNot mangling homebrew as we are not running in CI"
fi

if [[ "${OSX_SDK_DIR:-}" == "" ]]; then
  if [[ "${CI:-}" == "" ]]; then
    echo "Please set OSX_SDK_DIR to a directory where SDKs can be downloaded to. Aborting"
    exit 1
  else
    export OSX_SDK_DIR=/opt/conda-sdks
    /usr/bin/sudo mkdir -p "${OSX_SDK_DIR}"
    /usr/bin/sudo chown "${USER}" "${OSX_SDK_DIR}"
  fi
else
  if tmpf=$(mktemp -p "$OSX_SDK_DIR" tmp.XXXXXXXX 2>/dev/null); then
      rm -f "$tmpf"
      echo "OSX_SDK_DIR is writeable without sudo, continuing"
  else
      echo "User-provided OSX_SDK_DIR is not writeable for current user! Aborting"
      exit 1
  fi
fi

echo -e "\n\nRunning the build setup script."
source run_conda_forge_build_setup

# make sure there is a package directory so that artifact publishing works
mkdir -p "${CONDA_BLD_PATH}/osx-64/" "${CONDA_BLD_PATH}/osx-arm64/" "${CONDA_BLD_PATH}/noarch/"
# Make sure CONDA_BLD_PATH is a valid channel; only do it if noarch/repodata.json doesn't exist
# to save some time running locally
test -f "${CONDA_BLD_PATH}/noarch/repodata.json" || conda index "${CONDA_BLD_PATH}"

# Find the recipes from upstream:main in this PR and remove them.
echo ""
echo "Finding recipes merged in main and removing them from the build."
pushd ./recipes > /dev/null
if [ "${CI:-}" != "" ]; then
  git fetch --force origin main:main
fi
shopt -s extglob dotglob
git ls-tree --name-only main -- !(example|example-v1) | xargs -I {} sh -c "rm -rf {} && echo Removing recipe: {}"
shopt -u extglob dotglob
popd > /dev/null
echo ""

( endgroup "Configuring conda" ) 2> /dev/null

# Set the target arch or auto detect it
if [[ -z "${TARGET_ARCH}" ]]; then
  if [[ "$(uname -m)" == "arm64" ]]; then
    TARGET_ARCH="arm64"
  else
    TARGET_ARCH="64"
  fi
else
  echo "TARGET_ARCH is set to ${TARGET_ARCH}"
fi

# We just want to build all of the recipes.
echo "Building all recipes"
python .ci_support/build_all.py --arch ${TARGET_ARCH}

( startgroup "Inspecting artifacts" ) 2> /dev/null
# inspect_artifacts was only added in conda-forge-ci-setup 4.6.0; --all-packages in 4.9.3
command -v inspect_artifacts >/dev/null 2>&1 && inspect_artifacts --all-packages || echo "inspect_artifacts needs conda-forge-ci-setup >=4.9.3"
( endgroup "Inspecting artifacts" ) 2> /dev/null
