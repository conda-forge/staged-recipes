cargo auditable install --locked --no-track --bins --root "%LIBRARY_PREFIX%" --path .
if errorlevel 1 exit /b 1

cargo-bundle-licenses --format yaml --output ./THIRDPARTY.yml
if errorlevel 1 exit /b 1
