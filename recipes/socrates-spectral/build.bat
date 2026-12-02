@echo on
rem Same as build.sh; the package is noarch, so staged-recipes' win job builds it too.
for %%d in (ga9_solar_var gj1214b hd209458b k2_18b proxb thai) do (
  xcopy /E /I /Y /Q %%d "%PREFIX%\share\socrates-spectral\%%d"
  if errorlevel 1 exit 1
)
mkdir "%PREFIX%\etc\conda\activate.d" "%PREFIX%\etc\conda\deactivate.d"
copy "%RECIPE_DIR%\activate.sh" "%PREFIX%\etc\conda\activate.d\socrates-spectral.sh"
copy "%RECIPE_DIR%\deactivate.sh" "%PREFIX%\etc\conda\deactivate.d\socrates-spectral.sh"
