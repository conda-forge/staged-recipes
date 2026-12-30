@echo on
setlocal EnableDelayedExpansion

set "npm_config_update_notifier=false"
set "PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1"

:: Install the JavaScript only. Every native addon is compiled below.
call npm pack --ignore-scripts
if errorlevel 1 exit /b 1
call npm install --global --prefix "%PREFIX%" --ignore-scripts "%SRC_DIR%\arabold-docs-mcp-server-%PKG_VERSION%.tgz"
if errorlevel 1 exit /b 1

set "modules=%PREFIX%\node_modules\@arabold\docs-mcp-server\node_modules"

:: Remove prebuilt binaries that nothing loads at run time. See build.sh.
rmdir /s /q "%modules%\typescript"
rmdir /s /q "%modules%\@typescript"
del /q "%modules%\.bin\tsc*" "%modules%\.bin\tsserver*"
for %%a in (go java javascript python typescript) do del /q "%modules%\tree-sitter-%%a\*.wasm"
:: Test fixtures with a non-ASCII file name, which break conda-forge's tools.
rmdir /s /q "%modules%\@fastify\send\test"
if errorlevel 1 exit /b 1

:: --- Node addons built with node-gyp ---
:: Node 24 headers need C++20, but tree-sitter asks for C++17.
python -c "import sys,pathlib; p=pathlib.Path(sys.argv[1]); p.write_text(p.read_text().replace('c++17','c++20'))" "%modules%\tree-sitter\binding.gyp"
if errorlevel 1 exit /b 1

for %%a in (tree-sitter tree-sitter-go tree-sitter-java tree-sitter-javascript tree-sitter-python tree-sitter-typescript better-sqlite3) do (
  rmdir /s /q "%modules%\%%a\prebuilds"
  pushd "%modules%\%%a"
  call node-gyp rebuild --release --arch=x64 --force_build=1
  if errorlevel 1 exit /b 1
  mkdir keep
  move build\Release\*.node keep\
  if errorlevel 1 exit /b 1
  if exist keep\test_extension.node del keep\test_extension.node
  rmdir /s /q build
  mkdir build
  move keep build\Release
  if errorlevel 1 exit /b 1
  popd
)

:: --- sqlite-vec: use conda-forge's library ---
for /d %%d in ("%modules%\sqlite-vec-*") do rmdir /s /q "%%d"
mkdir "%modules%\sqlite-vec-windows-x64"
copy "%LIBRARY_LIB%\sqlite-vec\vec0.dll" "%modules%\sqlite-vec-windows-x64\vec0.dll"
if errorlevel 1 exit /b 1
echo {"name":"sqlite-vec-windows-x64","version":"0.0.0"}> "%modules%\sqlite-vec-windows-x64\package.json"

:: --- xberg: Rust addon ---
findstr /c:"\"version\": \"%XBERG_VERSION%\"" "%modules%\@xberg-io\xberg\package.json"
if errorlevel 1 exit /b 1
for /d %%d in ("%modules%\@xberg-io\xberg-*") do rmdir /s /q "%%d"

:: The crates look for import libraries without conda-forge's name suffixes.
mkdir "%SRC_DIR%\implib"
copy "%LIBRARY_LIB%\onnxruntime_conda.lib" "%SRC_DIR%\implib\onnxruntime.lib"
if errorlevel 1 exit /b 1
for %%f in ("%LIBRARY_LIB%\leptonica-*.lib") do copy "%%f" "%SRC_DIR%\implib\leptonica.lib"
if not exist "%SRC_DIR%\implib\leptonica.lib" exit /b 1

:: Use conda-forge's ONNX Runtime; never download one.
set "ORT_STRATEGY=system"
set "ORT_LIB_LOCATION=%SRC_DIR%\implib"
set "ORT_SKIP_DOWNLOAD=1"
set "ORT_PREFER_DYNAMIC_LINK=1"
set "CARGO_PROFILE_RELEASE_STRIP=symbols"
:: Upstream's cargo config asks for rust-lld, which conda-forge does not ship.
set "CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER=link.exe"
:: Use the parser sources from the recipe; never download them.
set "TSLP_SOURCE_BUNDLE_URL=file://%SRC_DIR:\=/%/parser-sources.tar.zst"
:: Keep paths short.
set "CARGO_TARGET_DIR=%SRC_DIR%\t"

pushd xberg
cargo auditable build --release --locked --package xberg-node --target x86_64-pc-windows-msvc
if errorlevel 1 exit /b 1
copy "%CARGO_TARGET_DIR%\x86_64-pc-windows-msvc\release\xberg_node.dll" "%modules%\@xberg-io\xberg\xberg-node.win32-x64-msvc.node"
if errorlevel 1 exit /b 1
pushd crates\xberg-node
cargo-bundle-licenses --format yaml --output "%SRC_DIR%\xberg\THIRDPARTY.yml"
if errorlevel 1 exit /b 1
popd
python -c "import tarfile; open('COPYING.MPL','wb').write(tarfile.open('crates/xberg-libwpd/vendor/libwpd-0.10.3.tar.gz').extractfile('libwpd-0.10.3/COPYING.MPL').read())"
if errorlevel 1 exit /b 1
popd

:: --- Licenses of the bundled JavaScript packages ---
set "pnpm_config_pm_on_fail=ignore"
call pnpm install --prod --ignore-scripts --no-frozen-lockfile
if errorlevel 1 exit /b 1
call pnpm licenses list --prod --json > licenses.json
if errorlevel 1 exit /b 1
call pnpm-licenses generate-disclaimer --prod --json-input --output-file=third-party-licenses.txt < licenses.json
if errorlevel 1 exit /b 1
