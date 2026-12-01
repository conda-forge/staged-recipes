"""Build and install fdoc with fpm, for the conda package (see recipe.yaml).

fpm fetches the dependencies in fpm.toml during the build. The compiler and flags are those of
the conda build environment.
"""

import os
import subprocess
import sys

env = dict(os.environ)
if sys.platform == "win32":
    # fpm detects Windows from OS=Windows_NT, which the build environment does not pass on;
    # without it, fpm takes the system for Unix and runs Unix commands (`mkdir -p`)
    env.setdefault("OS", "Windows_NT")
    # fpm before 0.14 on MinGW could corrupt its heap in libgfortran's save and restore of the
    # locale around formatted I/O (fixed in fortran-lang/fpm#1377), mostly when its threads did
    # that at once; one thread made that rare, and does no harm
    env["OMP_NUM_THREADS"] = "1"
env["FPM_FC"] = os.environ.get("FC", "gfortran")
# the archiver and C compiler of the toolchain too: otherwise fpm picks its own, on Windows the
# MSVC `lib`, which is not there (the fpm feedstock sets these as well). On macOS `llvm-ar`, not
# the cctools `ar` of $AR: with an archiver given, fpm before 0.14 decided whether to pass the object
# files in a response file (`@file`) from an uninitialized variable (fixed in fortran-lang/fpm#1389),
# and the cctools `ar` does not read those, while `llvm-ar` does
if sys.platform == "darwin":
    env["FPM_AR"] = "llvm-ar"
else:
    env["FPM_AR"] = os.environ.get("AR", "ar")
if "CC" in os.environ:
    env["FPM_CC"] = os.environ["CC"]
# and the C++ compiler, which fpm checks for OpenMP; otherwise it looks for `g++`
if "CXX" in os.environ:
    env["FPM_CXX"] = os.environ["CXX"]
env["FPM_FFLAGS"] = os.environ.get("FFLAGS", "")
env["FPM_LDFLAGS"] = os.environ.get("LDFLAGS", "")

# executables go to $PREFIX/bin, or %LIBRARY_PREFIX%\bin on Windows
prefix = os.environ["LIBRARY_PREFIX"] if sys.platform == "win32" else os.environ["PREFIX"]
subprocess.run(["fpm", "install", "--profile", "release", "--prefix", prefix, "--verbose"],
               cwd=os.environ["SRC_DIR"], env=env, check=True)
