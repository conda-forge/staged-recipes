@echo on

:: make sure the bundled copies cannot be picked up
rmdir /s /q submodules\manifold submodules\Clipper2 submodules\OpenCSG submodules\mimalloc src\ext\hidapi
if %ERRORLEVEL% neq 0 exit 1
echo #include ^<nlohmann/json.hpp^> > src\ext\json\json.hpp

for %%f in (locale\*.po) do (
  if not exist locale\%%~nf\LC_MESSAGES mkdir locale\%%~nf\LC_MESSAGES
  msgfmt -o locale\%%~nf\LC_MESSAGES\openscad.mo %%f
  if errorlevel 1 exit 1
)

:: QScintilla is a DLL, its meta objects have to be imported
set "CXXFLAGS=%CXXFLAGS% /DQSCINTILLA_DLL /bigobj /EHsc"

cmake -S . -B build -G Ninja %CMAKE_ARGS% ^
  -DCMAKE_EXE_LINKER_FLAGS="/manifest:no" ^
  -DENABLE_CAIRO=ON ^
  -DENABLE_HIDAPI=ON ^
  -DENABLE_QTDBUS=OFF ^
  -DENABLE_SPNAV=OFF ^
  -DENABLE_TESTS=OFF ^
  -DLib3MF_LIBRARY="%LIBRARY_LIB%\lib3mf.lib" ^
  -DOPENCSG_INCLUDE_DIRS="%LIBRARY_INC%" ^
  -DUSE_BUILTIN_CLIPPER2=OFF ^
  -DUSE_BUILTIN_MANIFOLD=OFF ^
  -DUSE_BUILTIN_OPENCSG=OFF ^
  -DUSE_CCACHE=OFF ^
  -DUSE_MIMALLOC=OFF ^
  -DUSE_QT6=ON
if %ERRORLEVEL% neq 0 exit 1

cmake --build build --parallel %CPU_COUNT%
if %ERRORLEVEL% neq 0 exit 1

cmake --install build
if %ERRORLEVEL% neq 0 exit 1
