@echo on
setlocal

rem GHC_TRIPLE (from recipe.yaml) is the TARGET triple.
rem HADDOCK is not set: no conda-forge ghc ships a plain bin/haddock.
if not exist "%PREFIX%\etc\conda\env_vars.d" mkdir "%PREFIX%\etc\conda\env_vars.d"
if errorlevel 1 exit /b 1

(
echo {
echo   "GHC": "%GHC_TRIPLE%-ghc",
echo   "GHC_PKG": "%GHC_TRIPLE%-ghc-pkg",
echo   "HSC2HS": "%GHC_TRIPLE%-hsc2hs",
echo   "CONDA_GHC_COMPILER": "1"
echo }
) > "%PREFIX%\etc\conda\env_vars.d\%PKG_NAME%.json"
if errorlevel 1 exit /b 1
