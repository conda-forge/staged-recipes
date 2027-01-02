"""Check the installed extension and NumPy bridge without RDKit."""

import cosmolkit as ck
import numpy as np

mol = ck.Molecule.from_smiles("CCO")
assert mol.num_atoms == 3
assert mol.to_inchi_key() == "LFQSCWFLJHTTHZ-UHFFFAOYSA-N"
bits = mol.fingerprint_morgan().to_numpy()
assert bits.dtype == np.uint8 and bits.any()
