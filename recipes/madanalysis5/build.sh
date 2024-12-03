#!/usr/bin/env bash
set -euxo pipefail

MA5_BASE="${PREFIX}/lib/madanalysis5"

mkdir -p "${MA5_BASE}"
cp -a bin madanalysis tools "${MA5_BASE}/"

# MG5aMC (madgraph/various/misc.py) and MA5's own MA5Interpreter read the
# release from version.txt, which only MG5aMC's installer creates
MA5_DATE="$(sed -n 's/^date = "\(.*\)"$/\1/p' bin/ma5)"
test -n "${MA5_DATE}"
printf 'MA5 version : %s\nDate : %s\n' "${PKG_VERSION}" "${MA5_DATE}" > "${MA5_BASE}/version.txt"

# The compiler MA5 writes into its Makefiles is the one ROOT was built with.
# root_base depends on that compiler, so it exists in every environment.
MA5_CXX="${PREFIX}/bin/$("${PREFIX}/bin/root-config" --cxx)"
test -x "${MA5_CXX}"

cat >> "${MA5_BASE}/madanalysis/input/installation_options.dat" <<EOT

# ----conda-forge----
# Dependencies come from the conda environment. Absolute paths are rewritten
# by conda when the package is installed.
cxx_compiler = ${MA5_CXX}
prebuilt = 1
root_bin_path = ${PREFIX}/bin
fastjet_bin_path = ${PREFIX}/bin
zlib_includes = ${PREFIX}/include
zlib_libs = ${PREFIX}/lib
# conda-forge's delphes vendors FastJet and exports its symbols, which clash
# with fastjet-cxx in the same process (segfault in FastJetFinder)
delphes_veto = 1
delphesMA5tune_veto = 1
EOT

mkdir -p "${PREFIX}/bin"
ln -s ../lib/madanalysis5/bin/ma5 "${PREFIX}/bin/ma5"

# Compile SampleAnalyzer and run MA5's own test programs.
# prebuilt = 1 only skips the build when the libraries already exist.
export PYTHONDONTWRITEBYTECODE=1
# MA5 runs make -j<multiprocessing.cpu_count()>. Python >= 3.13 lets
# PYTHON_CPU_COUNT override that count, so this honors CPU_COUNT.
if [[ -n "${CPU_COUNT:-}" ]]; then
    export PYTHON_CPU_COUNT="${CPU_COUNT}"
fi
echo "quit" > quit.ma5
"${PREFIX}/bin/python" "${MA5_BASE}/bin/ma5" --forced --script quit.ma5

# MA5 exits with status 0 when the build fails
for name in commons process zlib fastjet root; do
    test -f "${MA5_BASE}/tools/SampleAnalyzer/Lib/lib${name}_for_ma5.so"
done
test -x "${MA5_BASE}/tools/SampleAnalyzer/Bin/TestSampleAnalyzer"

# Remove build-time state that must not be shipped
find "${MA5_BASE}" -name '*.log' -delete
rm -f "${MA5_BASE}/tools/architecture.ma5" "${MA5_BASE}/.ma5history" "${MA5_BASE}/.github_meta.log"

# Set MA5_BASE when the environment is activated
for script in activate deactivate; do
    mkdir -p "${PREFIX}/etc/conda/${script}.d"
    for shell in sh csh fish; do
        cp "${RECIPE_DIR}/${script}.${shell}" "${PREFIX}/etc/conda/${script}.d/${PKG_NAME}-${script}.${shell}"
    done
done
