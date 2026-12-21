@echo on

rem Upstream stamps the release version into the crates and npm packages
set "GIT_VERSION=%PKG_VERSION%"
node .backstage\version.cjs
if errorlevel 1 exit 1

cd pagefind_web_js
call npm ci
if errorlevel 1 exit 1
call npm run build-coupled
if errorlevel 1 exit 1
cd ..

cd pagefind_web
node "%RECIPE_DIR%\build_wasm.cjs"
if errorlevel 1 exit 1
cd ..

for %%d in (pagefind_ui\default pagefind_ui\modular pagefind_ui\component pagefind_playground) do (
    pushd %%d
    call npm ci
    if errorlevel 1 exit 1
    call npm run build
    if errorlevel 1 exit 1
    popd
)

cd pagefind
cargo-bundle-licenses --format yaml --output ..\THIRDPARTY.yml
if errorlevel 1 exit 1

if not exist "%LIBRARY_BIN%" mkdir "%LIBRARY_BIN%"

cargo build --release --locked
if errorlevel 1 exit 1
for /r ..\target %%i in (pagefind.exe) do if exist "%%i" copy /y "%%i" "%LIBRARY_BIN%\pagefind.exe"
if errorlevel 1 exit 1

cargo build --release --locked --features extended
if errorlevel 1 exit 1
for /r ..\target %%i in (pagefind.exe) do if exist "%%i" copy /y "%%i" "%LIBRARY_BIN%\pagefind_extended.exe"
if errorlevel 1 exit 1
