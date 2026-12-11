cmake -B build -S $SRC_DIR -DBUILD_SHARED_LIBS=YES -DENABLE_TESTS:BOOL=ON \
      -DCMAKE_FIND_PACKAGE_PREFER_CONFIG:BOOL=ON $CMAKE_ARGS
cmake --build build --parallel ${CPU_COUNT}
cmake --build build --target test_regr_lin_av
cd build/Tests
./test_regr_lin_av
cd -
cmake --install build
