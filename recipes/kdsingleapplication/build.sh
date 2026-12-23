set -eu

cmake -B build -G Ninja \
    ${CMAKE_ARGS:-} \
    -DKDSingleApplication_QT6=ON \
    -DKDSingleApplication_EXAMPLES=OFF \
    -DKDSingleApplication_TESTS=OFF
cmake --build build
cmake --install build
