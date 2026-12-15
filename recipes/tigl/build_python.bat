REM Builds only the python bindings (SWIG "internal" bindings + ctypes wrapper tigl3wrapper.py)
REM against the libtigl that is installed in %LIBRARY_PREFIX% (built once by build_core.bat), see
REM patches/build-bindings-against-installed-tigl.patch (TIGL_USE_INSTALLED_LIBRARY).

mkdir build_python
cd build_python

cmake %CMAKE_ARGS% -G "Ninja" -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
 -DCMAKE_BUILD_TYPE=Release ^
 -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%" ^
 -DCMAKE_SYSTEM_PREFIX_PATH="%LIBRARY_PREFIX%" ^
 -DTIGL_USE_INSTALLED_LIBRARY=ON ^
 -DTIGL_USE_INTERNAL_BOOST=OFF ^
 -DTIGL_BINDINGS_PYTHON=ON ^
 -DTIGL_BINDINGS_PYTHON_INTERNAL=ON ^
 -DPythonOCC_SOURCE_DIR="%SRC_DIR%\thirdparty\pythonocc-core" ^
 -DPython3_FIND_STRATEGY=LOCATION ^
 -DPython3_FIND_REGISTRY=NEVER ^
 ..
if errorlevel 1 exit 1

cmake --build .
if errorlevel 1 exit 1

cmake --build . --target install --config Release
if errorlevel 1 exit 1

REM tigl's own build now computes the python site-packages location via Python's sysconfig
REM instead of the removed distutils.sysconfig (see patches/fix-python-site-packages-detection.patch),
REM so files land under Lib\site-packages relative to CMAKE_INSTALL_PREFIX -- but that is
REM %LIBRARY_PREFIX% here (see the cmake call above), not %PREFIX%\Lib\site-packages (%SP_DIR%), so
REM a move across that split is still required.
move "%LIBRARY_PREFIX%\Lib\site-packages\tigl3" "%SP_DIR%"
if errorlevel 1 exit 1

REM The egg-info file is necessary because some packages,
REM might require tigl3 in their setup.py.
REM See https://setuptools.readthedocs.io/en/latest/pkg_resources.html#workingset-objects

set egg_info=%SP_DIR%\tigl3-%PKG_VERSION%.egg-info
echo>%egg_info% Metadata-Version: 2.1
echo>>%egg_info% Name: tigl3
echo>>%egg_info% Version: %PKG_VERSION%
echo>>%egg_info% Summary: The TiGL Geometry Library to process aircraft geometries in pre-design
echo>>%egg_info% Platform: UNKNOWN
