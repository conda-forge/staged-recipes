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

REM Windows symlinks need elevated privileges and a built package archive
REM can't preserve a hardlink/junction's dedup anyway, so just keep the
REM wheel's own bundled tableauhyperapi.dll and hyper\ engine dir as-is.
