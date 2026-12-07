curl -sL -O "%TABLEAU_URL%" || exit /b 1

for %%f in (*.whl) do set WHEEL_FILE=%%f

for /f "skip=1 tokens=*" %%h in ('certutil -hashfile "%WHEEL_FILE%" SHA256') do (
  if not defined ACTUAL_SHA256 set ACTUAL_SHA256=%%h
)
if /i not "%ACTUAL_SHA256%"=="%TABLEAU_SHA256%" (
  echo sha256 mismatch for %TABLEAU_URL%: expected %TABLEAU_SHA256%, got %ACTUAL_SHA256%
  exit /b 1
)

%PYTHON% -m pip install "%WHEEL_FILE%" -vv || exit /b 1

set DIST_INFO=%PREFIX%\Lib\site-packages\tableauhyperapi-%PKG_VERSION%.dist-info
copy /Y "%DIST_INFO%\LICENSE" . || exit /b 1
copy /Y "%DIST_INFO%\NOTICES.txt" . || exit /b 1
copy /Y "%DIST_INFO%\HYPER_API_OSS_disclosure.txt" . || exit /b 1

REM The wheel bundles its own copy of the client library and Hyper engine.
REM tableauhyperapi.impl.util.find_hyper_api_library() honors a HYPER_API_PATH
REM env var before falling back to its own bundled bin\, so point that at
REM libtableauhyperapi's install (%LIBRARY_BIN%, already on PATH) via
REM activate/deactivate scripts instead of duplicating ~200MB of binaries,
REM then drop the wheel's own bundled copies.
if not exist "%PREFIX%\etc\conda\activate.d" mkdir "%PREFIX%\etc\conda\activate.d" || exit /b 1
if not exist "%PREFIX%\etc\conda\deactivate.d" mkdir "%PREFIX%\etc\conda\deactivate.d" || exit /b 1
(
  echo @echo off
  echo set "HYPER_API_PATH=%%CONDA_PREFIX%%\Library\bin"
) > "%PREFIX%\etc\conda\activate.d\tableauhyperapi-activate.bat" || exit /b 1
(
  echo @echo off
  echo set "HYPER_API_PATH="
) > "%PREFIX%\etc\conda\deactivate.d\tableauhyperapi-deactivate.bat" || exit /b 1

set PKG_BIN=%PREFIX%\Lib\site-packages\tableauhyperapi\bin
del /F /Q "%PKG_BIN%\tableauhyperapi.dll" || exit /b 1
rmdir /S /Q "%PKG_BIN%\hyper" || exit /b 1
