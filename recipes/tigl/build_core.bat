REM Builds the python-independent part of TiGL once: the tigl3 shared library (C API), the internal
REM C++ headers + tigl3_cpp CMake config (needed to build the python bindings in build_python.bat
REM against this installed library) and TiGLCreator. The python bindings are built per python
REM version in build_python.bat.

mkdir build_core
cd build_core

REM TIGL_CREATOR_BUNDLE_DEPENDENCIES=OFF (patches/disable-creator-dependency-bundling.patch) and
REM CMAKE_INSTALL_SYSTEM_RUNTIME_LIBS_SKIP=ON keep upstream's standalone-installer logic from copying
REM Qt/tixi/MSVC runtime DLLs and Qt plugins into the package; conda provides those as dependencies.
cmake %CMAKE_ARGS% -G "Ninja" -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
 -DCMAKE_BUILD_TYPE=Release ^
 -DTIGL_USE_INTERNAL_BOOST=OFF ^
 -DTIGL_CREATOR_BUNDLE_DEPENDENCIES=OFF ^
 -DCMAKE_INSTALL_SYSTEM_RUNTIME_LIBS_SKIP=ON ^
 -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%" ^
 -DCMAKE_SYSTEM_PREFIX_PATH="%LIBRARY_PREFIX%" ^
 -DTIGL_CONCAT_GENERATED_FILES=OFF ^
 -DTIGL_BINDINGS_PYTHON=OFF ^
 -DTIGL_BINDINGS_INSTALL_CPP=ON ^
 -DTIGL_INSTALL_STATIC_LIBRARY=OFF ^
 -DTIGL_CREATOR=ON ^
 ..
if errorlevel 1 exit 1

cmake --build .
if errorlevel 1 exit 1

cmake --build . --target install --config Release
if errorlevel 1 exit 1
