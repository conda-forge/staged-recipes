#!/bin/bash
set -euo pipefail

# The tools that the engine needs are host requirements (see recipe.yaml),
# so configure finds them under $PREFIX and writes paths that conda
# relocates. Put $PREFIX/bin first, so that neither $BUILD_PREFIX nor the
# build machine's own tools can win.
export PATH="${PREFIX}/bin:${PATH}"

# Optional tools, which are not requirements of the package: the
# interpreters of processes written in R, Perl or Groovy, Docker for
# processes that run in a container, and a few more. configure would
# write the path where the build machine has one, or nothing where it
# has none; either way, wrong where the package runs. Presetting the
# cache variable of each makes configure keep a bare name instead, which
# is then looked up in the PATH at run time, as the Slurm commands are
# (see configure.ac).
optional_tools=(
    ac_cv_path_RSCRIPT=Rscript
    ac_cv_path_PERL=perl
    ac_cv_path_GROOVY=groovy
    ac_cv_path_JAVA=java
    ac_cv_path_DOCKER=docker
    ac_cv_path_SSH=ssh
    ac_cv_path_WGET=wget
    ac_cv_path_PANDOC=pandoc
    ac_cv_path_BATS=bats
    ac_cv_path_PYTEST=pytest
)

# conda, which configure takes from CONDA_EXE or from the PATH: none, as the
# one of the build machine does not exist where the package runs. The
# engine then takes the one of CONDA_EXE at run time, which conda sets in
# every shell where it is initialized.
unset CONDA_EXE _CONDA_EXE
optional_tools+=(ac_cv_path_CONDA_CMD=)

# The engine's Python modules: by default automake installs them into
# lib/python3.X/site-packages, 3.X being the Python of this build, while
# the package runs with any Python 3. The installed scripts name that
# directory by its absolute path, so it can be one that does not depend
# on the version.
python_dirs=(
    am_cv_python_pythondir="${PREFIX}/lib/debasher/python"
    am_cv_python_pyexecdir="${PREFIX}/lib/debasher/python"
)

# npm keeps its cache in the work directory of the build, not in the home
# directory of who builds.
export npm_config_cache="${PWD}/.npm_cache"

./configure --prefix="${PREFIX}" "${optional_tools[@]}" "${python_dirs[@]}"
# NODE only names the Node.js that the launcher of the MCP server tries
# first: the one of this build does not exist where the package runs, and
# without it the launcher takes the one in the PATH.
make -j"${CPU_COUNT}" NODE=
make install NODE=

# Automake byte-compiles the engine's Python modules into __pycache__
# directories under $PREFIX. They are not needed (Python compiles them
# again on first import), and a noarch package must not carry bytecode
# of the Python it was built with.
find "${PREFIX}" -name '__pycache__' -type d -exec rm -rf {} +

# The Python SDK (the package debasher) is installed in the Python
# directory above, which is not on the path of the environment's Python.
# Activating the environment puts it in PYTHONPATH, so that a program
# of a user imports debasher as debasher_build does for a description.
mkdir -p "${PREFIX}/etc/conda/activate.d" "${PREFIX}/etc/conda/deactivate.d"
cat > "${PREFIX}/etc/conda/activate.d/debasher.sh" <<'EOF'
export DEBASHER_PYTHONPATH_BEFORE="${PYTHONPATH:-}"
export PYTHONPATH="${CONDA_PREFIX}/lib/debasher/python${PYTHONPATH:+:${PYTHONPATH}}"
EOF
cat > "${PREFIX}/etc/conda/deactivate.d/debasher.sh" <<'EOF'
if [ -n "${DEBASHER_PYTHONPATH_BEFORE:-}" ]; then
    export PYTHONPATH="${DEBASHER_PYTHONPATH_BEFORE}"
else
    unset PYTHONPATH
fi
unset DEBASHER_PYTHONPATH_BEFORE
EOF
