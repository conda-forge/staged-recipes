#!/usr/bin/env bash
set -euxo pipefail

# The engine builds with conda-forge's compiler; the Metal kernels with
# `xcrun -sdk macosx metal` of the runner's Xcode (the Makefile's default),
# as conda-forge ships no Metal compiler. conda-forge's libc++ provides the
# symbols the availability annotations of the targeted macOS hide
# (std::from_chars for floating point).
export CXXFLAGS="${CXXFLAGS} -D_LIBCPP_DISABLE_AVAILABILITY"
make -j"${CPU_COUNT}" all \
    CXX="${CXX}" \
    AR="${AR}" \
    BUILD_ID_PYTHON="${BUILD_PREFIX}/bin/python"

# The runtime layout of upstream's release archive (dev/tools/package.py):
# the allowlisted sources, the engine and release.json, which marks the
# installation as packaged.
root="${PREFIX}/libexec/splash"
mkdir -p "${root}"
"${BUILD_PREFIX}/bin/python" -c 'import sys; from pathlib import Path; from dev.tools import package; package.stage_runtime(Path(sys.argv[1]), sys.argv[2])' \
    "${root}" "${PKG_VERSION}"

mkdir -p "${PREFIX}/bin"
cat > "${PREFIX}/bin/splash" <<EOF
#!/bin/sh
exec "${PREFIX}/bin/python3" -u "${root}/install/launcher.py" "\$@"
EOF
chmod 0755 "${PREFIX}/bin/splash"

# Linked, not copied: the completions find their helper beside their target.
completions=../../../libexec/splash/install/completions
mkdir -p \
    "${PREFIX}/share/zsh/site-functions" \
    "${PREFIX}/share/bash-completion/completions" \
    "${PREFIX}/share/fish/vendor_completions.d"
ln -s "${completions}/_splash" "${PREFIX}/share/zsh/site-functions/_splash"
ln -s "${completions}/splash.bash" "${PREFIX}/share/bash-completion/completions/splash"
ln -s "${completions}/splash.fish" "${PREFIX}/share/fish/vendor_completions.d/splash.fish"
