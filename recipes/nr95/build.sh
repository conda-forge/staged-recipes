cmake -B build -S $SRC_DIR -D BUILD_SHARED_LIBS:BOOL=YES \
      -D ENABLE_TESTS:BOOL=ON -D CMAKE_PREFIX_PATH:PATH=$CONDA_PREFIX \
      $CMAKE_ARGS
cmake --build build --parallel ${CPU_COUNT}
cmake --build build --target test_regr_lin_av
cd build/Tests
./test_regr_lin_av
cd -
cmake --install build
