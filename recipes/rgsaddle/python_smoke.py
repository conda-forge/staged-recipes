import os
import sys

import numpy as np

import rgsaddle

expected = os.environ["PKG_VERSION"]
if rgsaddle.__version__ != expected:
    sys.exit(f"version {rgsaddle.__version__} != {expected}")
if rgsaddle.ForceGate.MAX_FORCE_ON_ATOM != 2:
    sys.exit("ForceGate.MAX_FORCE_ON_ATOM")
for name in ("saddle_index", "connect"):
    if not callable(getattr(rgsaddle, name)):
        sys.exit(name)

curvatures = np.array([-1.0, 0.5, 2.0])


def surface(x):
    rows = np.asarray(x).reshape(-1, 3)
    gradient = rows * curvatures
    return 0.5 * np.sum(rows * gradient, axis=1), gradient


certificate = rgsaddle.saddle_index(surface, np.zeros(3))
if not certificate.certified or not certificate.converged or certificate.index != 1:
    sys.exit("expected a first-order saddle")
np.testing.assert_allclose(certificate.curvatures, curvatures, atol=1e-6)
