#!/bin/bash
set -euxo pipefail

# legacy code: GLU tessellator callbacks are passed without casts
export CFLAGS="${CFLAGS} -Wno-error=incompatible-pointer-types"

extra_args=()
if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" == "1" ]]; then
    # src/meta runs the cv tool during the build: make one for the build machine
    mkdir -p build-native
    ${CC_FOR_BUILD} -std=gnu17 -w -O2 -Isrc/common \
        src/meta/cv.c src/meta/mfio.c src/meta/cvhfio.c src/meta/syscalls.c src/meta/misc.c \
        src/common/error.c src/common/savestr.c src/common/eputs.c src/common/wputs.c \
        src/common/quit.c -lm -o build-native/cv
    extra_args+=("-DRAD_CV_EXECUTABLE=${PWD}/build-native/cv")
fi
if [[ "${target_platform}" == osx-* ]]; then
    # no GLX on macOS: keep the X11 tools, skip the OpenGL ones (ogl.hdi, glrad)
    extra_args+=("-DCMAKE_DISABLE_FIND_PACKAGE_OpenGL=ON")
fi

cmake -S . -B build -G "Unix Makefiles" ${CMAKE_ARGS} ${extra_args[@]+"${extra_args[@]}"} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_STANDARD=17 \
    -DCMAKE_DISABLE_FIND_PACKAGE_Git=ON \
    -DPROJECT_VERSION_TWEAK="${PKG_VERSION##*.}" \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DBUILD_HEADLESS=OFF \
    -DBUILD_QT=OFF \
    -DBUILD_LIBTIFF=OFF \
    -DBUILD_SHARED_LIBS=OFF \
    -DRAD_LIBDIR=share/radiance

cmake --build build --parallel "${CPU_COUNT}"

if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" != "1" ]]; then
    # the tests depend on each other (pcond reads the rpict output): run them serially.
    # test_falsecolor is stale: it expects "pcomb" in the output header, but falsecolor
    # now writes its own command line there (falsecolor is exercised in the package tests)
    (cd build && ctest --output-on-failure -E test_falsecolor)
fi

cmake --install build

# internal static libraries are installed next to the executables: drop them
rm -f "${PREFIX}"/bin/*.a

# point the csh and Perl scripts at the interpreters from the environment
# (only the files Radiance installed, not those of the host dependencies)
while IFS= read -r f; do
    [[ "$f" == "${PREFIX}/bin/"* && -f "$f" && ! -L "$f" ]] || continue
    [[ "$(head -c 2 "$f")" == "#!" ]] || continue
    sed -i.bak -E \
        -e "1s|^#![[:space:]]*/bin/csh|#!${PREFIX}/bin/tcsh|" \
        -e "1s|^#![[:space:]]*/usr/bin/perl|#!${PREFIX}/bin/perl|" \
        "$f"
    rm -f "$f.bak"
done < build/install_manifest.txt
