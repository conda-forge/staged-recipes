@echo on

cd packages\protobuf-py-ext
if errorlevel 1 exit 1
cargo-bundle-licenses --format yaml --output "%SRC_DIR%\THIRDPARTY.yml"
if errorlevel 1 exit 1
%PYTHON% -m pip install . -vv
if errorlevel 1 exit 1
