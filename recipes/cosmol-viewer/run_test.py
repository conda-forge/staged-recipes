"""Exercise CK interop and the packaged renderer without opening a window."""

import os
from pathlib import Path
import subprocess

import cosmolkit as ck
import cosmol_viewer_native
from cosmol_viewer import Scene

mol = ck.Molecule.from_smiles("CO").with_added_3d_conformer([[0, 0, 0], [1.4, 0, 0]])
scene = Scene()
scene.set("molecule", mol)
scene.recenter_on(mol)

name = "cosmol-viewer-native.exe" if os.name == "nt" else "cosmol-viewer-native"
renderer = Path(cosmol_viewer_native.__file__).with_name(name)
# Without a parent IPC session, the renderer prints usage and exits before GL setup.
result = subprocess.run([renderer], capture_output=True, timeout=30)
assert result.returncode == 1 and b"Usage: cosmol-viewer-native" in result.stderr, result
