@echo on

cmake -S "%H5PL_SUBDIR%" -B "build-%H5PL_SUBDIR%" -G Ninja %CMAKE_ARGS% ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DH5PL_ALLOW_EXTERNAL_SUPPORT=NO ^
  -DH5PL_BUILD_TESTING=OFF ^
  -DH5PL_BUILD_EXAMPLES=OFF ^
  -DHDF5_PACKAGE_NAME=hdf5 ^
  -DHDF5_NAMESPACE=hdf5:: ^
  -D%H5PL_ID%_PACKAGE_NAME=%H5PL_PACKAGE% ^
  -DH5%H5PL_ID%_INSTALL_LIB_DIR=lib/hdf5/plugin ^
  %H5PL_EXTRA_ARGS%
if errorlevel 1 exit 1
cmake --build "build-%H5PL_SUBDIR%"
if errorlevel 1 exit 1
cmake --install "build-%H5PL_SUBDIR%" --component libraries
if errorlevel 1 exit 1
