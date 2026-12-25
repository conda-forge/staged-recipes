import numpy as np

from pygrappa import cgrappa, grappa

rng = np.random.default_rng(0)
kspace = rng.standard_normal((16, 16, 2)) + 1j * rng.standard_normal((16, 16, 2))
calib = kspace[4:12, 4:12].copy()
undersampled = kspace.copy()
undersampled[::2] = 0

for reconstruct in (grappa, cgrappa):
    result = reconstruct(undersampled, calib, kernel_size=(3, 3))
    assert result.shape == kspace.shape
    assert np.isfinite(result).all()
    np.testing.assert_array_equal(result[1::2], kspace[1::2])
    assert np.all(np.abs(result[::2]) > 0)

np.testing.assert_array_equal(grappa(kspace, calib), kspace)
