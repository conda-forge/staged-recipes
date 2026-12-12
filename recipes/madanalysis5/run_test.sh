#!/usr/bin/env bash
set -euxo pipefail

# MA5_BASE is set by the package's activation script
test "${MA5_BASE}" = "${PREFIX}/lib/madanalysis5"
test -d "${MA5_BASE}"

ma5 --version
ma5 --help

# The shipped libraries must be used as they are: no rebuild, and no writes
# into the installation
find "${MA5_BASE}" -not -path '*/__pycache__*' | sort > files_before.txt

# Regression test for patches/fix-invalid-escape-sequences-in-string-literals.patch,
# not a step users need: no module may emit a SyntaxWarning (Python >= 3.12)
# when it is compiled, including modules the example analysis below does not
# import. compile() instead of compileall so that nothing is written into the
# install.
python -W error::SyntaxWarning -c '
import pathlib, sys
root = pathlib.Path(sys.argv[1])
for path in [*root.rglob("*.py"), root / "bin" / "ma5"]:
    compile(path.read_bytes(), str(path), "exec")
' "${MA5_BASE}"

# example.ma5 imports the 10-event LHE file that ships with MadAnalysis 5
cp "${MA5_BASE}/madanalysis/input/example.lhe" .
ma5 --script example.ma5 2>&1 | tee ma5_log.txt

# MA5 exits with status 0 on most errors
if grep -q "MA5-ERROR" ma5_log.txt; then exit 1; fi
if grep -q "SyntaxWarning" ma5_log.txt; then exit 1; fi
if grep -q "Building SampleAnalyzer libraries" ma5_log.txt; then exit 1; fi
grep -q "Using the pre-built MadAnalysis libraries" ma5_log.txt
test -x example/Build/MadAnalysis5job
test -s example/Output/HTML/MadAnalysis5job_0/index.html
test -s example/Output/SAF/_zz/MadAnalysis5job_0/Histograms/histos.saf
# example.lhe holds 10 events
grep -A1 "nevents" example/Output/SAF/_zz/_zz.saf | grep -qE "^[^#]+ 10 "

# Run the compiled analysis outside a ma5 session, as in expert mode. It needs
# MA5_BASE from the environment and finds its libraries through RPATH.
(
    cd example/Build
    env -u LD_LIBRARY_PATH -u DYLD_LIBRARY_PATH ./MadAnalysis5job ../Input/_zz.list 2>&1 | tee ../../job_log.txt
)
grep -q "Total number of processed events: 10\." job_log.txt
if grep -qE "ERROR|Segmentation" job_log.txt; then exit 1; fi

# Run the Delphes fast simulation, with the default (CMS) card
ma5 --recolevel --forced --script example_delphes.ma5 2>&1 | tee delphes_log.txt
if grep -qE "MA5-ERROR|segmentation violation" delphes_log.txt; then exit 1; fi
grep -q "Total number of processed events: 10\." delphes_log.txt
test -s example_delphes/Output/SAF/_zz/RecoEvents0_0/DelphesEvents.root

python test_mg5_interface.py "${MA5_BASE}"

find "${MA5_BASE}" -not -path '*/__pycache__*' | sort > files_after.txt
diff files_before.txt files_after.txt
