set -eu

cmake -B build -G Ninja \
    ${CMAKE_ARGS:-} \
    -DKDE_INSTALL_LIBDIR=lib \
    -DBUILD_TESTING=OFF
cmake --build build
cmake --install build
