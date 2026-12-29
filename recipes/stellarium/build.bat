@echo on

rem CMake treats backslashes in FetchContent SOURCE_DIR as escapes
set "SRC_DIR_FWD=%SRC_DIR:\=/%"

cmake -S . -B build -G Ninja ^
    %CMAKE_ARGS% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
    -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%" ^
    -DSTELLARIUM_RELEASE_BUILD=ON ^
    -DENABLE_QT6=ON ^
    -DENABLE_TESTING=OFF ^
    -DENABLE_CCACHE=OFF ^
    -DENABLE_SPEECH=OFF ^
    -DENABLE_SPOUT=OFF ^
    -DENABLE_GPS=ON ^
    -DENABLE_SHOWMYSKY=ON ^
    -DENABLE_XLSX=ON ^
    -DENABLE_INDI=ON ^
    -DPREFER_SYSTEM_INDILIB=OFF ^
    -DSCM_SHOULD_ENABLE_CONVERTER=OFF ^
    -DUSE_SYSTEM_ZLIB=ON ^
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON ^
    -DCPM_ShowMySky-Qt6_SOURCE="%SRC_DIR_FWD%/vendor/calcmysky" ^
    -DCPM_QXlsxQt6_SOURCE="%SRC_DIR_FWD%/vendor/qxlsx" ^
    -DCPM_md4c_SOURCE="%SRC_DIR_FWD%/vendor/md4c" ^
    -DCPM_indiclient_SOURCE="%SRC_DIR_FWD%/vendor/indi"
if %ERRORLEVEL% neq 0 exit /b 1

cmake --build build --parallel "%CPU_COUNT%"
if %ERRORLEVEL% neq 0 exit /b 1

cmake --install build
if %ERRORLEVEL% neq 0 exit /b 1

rem Qt is provided by the conda environment; drop the Qt/MSVC runtime copies
rem that Stellarium's install step deploys with windeployqt.
if exist "%LIBRARY_PREFIX%\qtstuff" rmdir /s /q "%LIBRARY_PREFIX%\qtstuff"
rem CalcMySky's standalone install rules put a stray copy of Qt DLLs and
rem ShowMySky artifacts in a top-level directory when built as a subproject.
if exist "%LIBRARY_PREFIX%\Stellarium" rmdir /s /q "%LIBRARY_PREFIX%\Stellarium"
