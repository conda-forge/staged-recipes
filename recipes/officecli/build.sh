#!/usr/bin/env brush
set -euxo pipefail

case "${target_platform}" in
  win-*)
    dotnet="${BUILD_PREFIX}/dotnet/dotnet.exe"
    appdir="${LIBRARY_PREFIX}/libexec/officecli"
    runtime_rel="../../../dotnet"
    ;;
  linux-*|osx-*)
    dotnet="${BUILD_PREFIX}/lib/dotnet/dotnet"
    appdir="${PREFIX}/libexec/officecli"
    runtime_rel="../../lib/dotnet"
    ;;
  *) echo "unsupported target platform: ${target_platform}" >&2; exit 1 ;;
esac

export DOTNET_CLI_USE_MSBUILD_SERVER=0
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_CLI_HOME="${SRC_DIR}/.dotnet"
# The .NET SDK needs a writable directory for named mutexes on Linux.
if [[ "${target_platform}" == linux-* ]]; then
  export XDG_RUNTIME_DIR="${SRC_DIR}/.dotnet/runtime"
  export XDG_DATA_HOME="${SRC_DIR}/.dotnet/data"
  mkdir -p -m 700 "${XDG_RUNTIME_DIR}"
fi
export NUGET_PACKAGES="${SRC_DIR}/.nuget/packages"
project=src/officecli/officecli.csproj
args=(--use-current-runtime -p:SelfContained=false -p:PublishSingleFile=false -p:PublishTrimmed=false)

"${dotnet}" restore "${project}" --disable-build-servers "${args[@]}" \
  --source "${SRC_DIR}/nuget" -p:NuGetAudit=false
"${dotnet}" publish "${project}" --disable-build-servers "${args[@]}" \
  --configuration Release --no-restore --output "${appdir}" \
  -p:AppHostDotNetSearch=AppRelative -p:AppHostRelativeDotNet="${runtime_rel}" \
  -p:Version="${PKG_VERSION}"

case "${target_platform}" in
  win-*)
    mkdir -p "${PREFIX}/Scripts"
    printf '%s\r\n' '@echo off' '"%~dp0..\Library\libexec\officecli\officecli.exe" %*' \
      > "${PREFIX}/Scripts/officecli.cmd"
    "${dotnet}" build-server shutdown
    ;;
  *)
    mkdir -p "${PREFIX}/bin"
    ln -s ../libexec/officecli/officecli "${PREFIX}/bin/officecli"
    ;;
esac
