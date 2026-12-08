for %%f in (*.whl) do set WHEEL_FILE=%%f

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
  echo REM Only back up if HYPER_API_PATH was actually set, so deactivate can
  echo REM fully unset it again instead of leaving it empty.
  echo if defined HYPER_API_PATH set "_TABLEAUHYPERAPI_HAD_HYPER_API_PATH=1"
  echo if defined HYPER_API_PATH set "_TABLEAUHYPERAPI_BACKUP_HYPER_API_PATH=%%HYPER_API_PATH%%"
  echo set "HYPER_API_PATH=%%CONDA_PREFIX%%\Library\bin"
) > "%PREFIX%\etc\conda\activate.d\tableauhyperapi-activate.bat" || exit /b 1
(
  echo @echo off
  echo if defined _TABLEAUHYPERAPI_HAD_HYPER_API_PATH set "HYPER_API_PATH=%%_TABLEAUHYPERAPI_BACKUP_HYPER_API_PATH%%"
  echo if not defined _TABLEAUHYPERAPI_HAD_HYPER_API_PATH set "HYPER_API_PATH="
  echo set "_TABLEAUHYPERAPI_HAD_HYPER_API_PATH="
  echo set "_TABLEAUHYPERAPI_BACKUP_HYPER_API_PATH="
) > "%PREFIX%\etc\conda\deactivate.d\tableauhyperapi-deactivate.bat" || exit /b 1

set PKG_BIN=%PREFIX%\Lib\site-packages\tableauhyperapi\bin
del /F /Q "%PKG_BIN%\tableauhyperapi.dll" || exit /b 1
rmdir /S /Q "%PKG_BIN%\hyper" || exit /b 1
