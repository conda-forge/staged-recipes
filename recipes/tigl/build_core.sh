set -euxo pipefail

# Builds the python-independent part of TiGL once: the tigl3 shared library (C API), the internal
# C++ headers + tigl3_cpp CMake config (needed to build the python bindings in build_python.sh
# against this installed library) and TiGLCreator. The python bindings are built per python
# version in build_python.sh.

mkdir -p build_core
cd build_core

cmake ${CMAKE_ARGS} -G "Ninja" -DCMAKE_INSTALL_PREFIX=$PREFIX \
 -DCMAKE_BUILD_TYPE=Release \
 -DCMAKE_PREFIX_PATH=$PREFIX \
 -DTIGL_USE_INTERNAL_BOOST=OFF \
 -DTIGL_CONCAT_GENERATED_FILES=OFF \
 -DTIGL_BINDINGS_PYTHON=OFF \
 -DTIGL_BINDINGS_INSTALL_CPP=ON \
 -DTIGL_INSTALL_STATIC_LIBRARY=OFF \
 -DTIGL_CREATOR=ON \
 -DBUNDLE_APPLE=OFF \
 ..

ninja
ninja install
