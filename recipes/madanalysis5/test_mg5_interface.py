"""Use MadAnalysis 5 the way MadGraph5_aMC@NLO 3.5.7 does.

cf. is_MA5_compatible_with_this_MG5 in madgraph/various/misc.py and
get_MadAnalysis5_interpreter in madgraph/interface/common_run_interface.py
"""

import logging
import sys
from pathlib import Path

ma5_path = Path(sys.argv[1])

assert (ma5_path / "bin" / "ma5").is_file()

version_lines = [
    line
    for line in (ma5_path / "version.txt").read_text().splitlines()
    if line.startswith("MA5 version :")
]
assert len(version_lines) == 1, version_lines
version = tuple(int(x) for x in version_lines[0].split(":")[1].strip().split("."))
assert version >= (1, 6, 32), version

# As CommonRunCmd.get_MadAnalysis5_interpreter in MG5aMC 3.5.7
# (madgraph/interface/common_run_interface.py) does: MA5 is not an installed
# Python package, so MG5aMC puts the MA5 directory on sys.path and passes it to
# MA5Interpreter as a str (MA5 builds paths by str concatenation).
sys.path.insert(0, str(ma5_path))
from madanalysis.interpreter.ma5_interpreter import MA5Interpreter  # noqa: E402

interpreter = MA5Interpreter(
    str(ma5_path),
    LoggerLevel=logging.INFO,
    LoggerStream=sys.stdout,
    forced=True,
    no_compilation=False,
)
archi_info = interpreter.main.archi_info
assert archi_info.has_root
assert archi_info.has_fastjet
assert archi_info.has_zlib
assert archi_info.has_delphes
interpreter.init_parton()
