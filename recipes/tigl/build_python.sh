set -euxo pipefail

# Builds only the python bindings (SWIG "internal" bindings + ctypes wrapper tigl3wrapper.py)
# against the libtigl that is installed in $PREFIX (built once by build_core.sh), see
# patches/build-bindings-against-installed-tigl.patch (TIGL_USE_INSTALLED_LIBRARY).

mkdir -p build_python
cd build_python

# Note: PythonOCC_SOURCE_DIR is explicitly pointed at the pythonocc-core SWIG sources vendored
# into thirdparty/pythonocc-core via the second `source:` entry in recipe.yaml (an intermediate
# solution until the pythonocc-core-feedstock ships these files directly). It must be set here
# rather than left to tigl's own cmake/FindPythonOCC.cmake to auto-detect, because
# conda's CMAKE_ARGS set CMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY, which would make find_path()
# restrict its search to $PREFIX and the sysroot and never see anything under $SRC_DIR.
cmake ${CMAKE_ARGS} -G "Ninja" -DCMAKE_INSTALL_PREFIX=$PREFIX \
 -DCMAKE_BUILD_TYPE=Release \
 -DCMAKE_PREFIX_PATH=$PREFIX \
 -DTIGL_USE_INSTALLED_LIBRARY=ON \
 -DTIGL_USE_INTERNAL_BOOST=OFF \
 -DTIGL_BINDINGS_PYTHON=ON \
 -DTIGL_BINDINGS_PYTHON_INTERNAL=ON \
 -DPython3_FIND_STRATEGY=LOCATION \
 -DPython3_FIND_FRAMEWORK=NEVER \
 -DPythonOCC_SOURCE_DIR=$SRC_DIR/thirdparty/pythonocc-core \
 ..

ninja
ninja install

# The egg-info file is necessary because some packages
# might require tigl3 in their setup.py.
# See https://setuptools.readthedocs.io/en/latest/pkg_resources.html#workingset-objects

cat > $SP_DIR/tigl3-$PKG_VERSION.egg-info <<FAKE_EGG
Metadata-Version: 2.1
Name: tigl3
Version: $PKG_VERSION
Summary: The TiGL Geometry Library to process aircraft geometries in pre-design
Platform: UNKNOWN
FAKE_EGG
