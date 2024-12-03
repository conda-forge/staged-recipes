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
# DelphesMA5tune is a Delphes 3.5.0 that contains its own FastJet, whose
# symbols clash with fastjet-cxx in the same process (crash in FastJetFinder)
delphesMA5tune_veto = 1
EOT

# Present Delphes in the layout of a Delphes source tree, where MA5's own
# 'install delphes' puts it. Do not use delphes_libs = ${PREFIX}/lib instead:
# to switch to DelphesMA5tune, MA5 renames the directory that holds libDelphes
# (InstallDelphes.Deactivate). The refuse-to-replace-Delphes patch blocks the
# known ways to get there, but if one is missed it must rename this tree of
# links, never ${PREFIX}/lib.
mkdir -p "${MA5_BASE}/tools/delphes/external"
for name in classes modules; do
    ln -s "../../../../include/${name}" "${MA5_BASE}/tools/delphes/${name}"
done
ln -s ../../../../../include/ExRootAnalysis "${MA5_BASE}/tools/delphes/external/ExRootAnalysis"
# MA5 looks for libDelphes.so on macOS too
ln -s "../../../libDelphes${SHLIB_EXT}" "${MA5_BASE}/tools/delphes/libDelphes.so"

# A wrapper instead of a link to bin/ma5, so that ma5 runs this environment's
# Python and programs without activation (see ma5_wrapper.sh)
sed "s|@PREFIX@|${PREFIX}|g" "${RECIPE_DIR}/ma5_wrapper.sh" > "${PREFIX}/bin/ma5"
chmod 755 "${PREFIX}/bin/ma5"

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
for name in commons process zlib fastjet root delphes; do
    test -f "${MA5_BASE}/tools/SampleAnalyzer/Lib/lib${name}_for_ma5.so"
done
test -x "${MA5_BASE}/tools/SampleAnalyzer/Bin/TestSampleAnalyzer"

# Remove build-time state that must not be shipped
find "${MA5_BASE}" -name '*.log' -delete
rm -f "${MA5_BASE}/tools/architecture.ma5" "${MA5_BASE}/.ma5history" "${MA5_BASE}/.github_meta.log"

# Set MA5_BASE when the environment is activated, for analyses compiled and run
# outside a ma5 session
for script in activate deactivate; do
    mkdir -p "${PREFIX}/etc/conda/${script}.d"
    for shell in sh csh fish; do
        cp "${RECIPE_DIR}/${script}.${shell}" "${PREFIX}/etc/conda/${script}.d/${PKG_NAME}-${script}.${shell}"
    done
done
